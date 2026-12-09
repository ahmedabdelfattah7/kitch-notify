import { cert, getApps, initializeApp, type App } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { z } from 'zod';

import { readConfig, type ApiConfig } from './env.js';
import { firestoreCampaigns, firestoreTeam, firestoreTemplates } from './firestore-stores.js';
import type { AppDeps, MemberRecord } from './types.js';

const MemberDoc = z.object({
  role: z.enum(['admin', 'sender']),
  name: z.string().max(120).optional(),
  disabled: z.boolean().optional(),
});

let cachedConfig: ApiConfig | undefined;
let notifyApp: App | undefined;

/** Read on first use, so a bad env fails requests, not the cold start. */
const config = (): ApiConfig => (cachedConfig ??= readConfig());

/** The kitch-notify Firebase app, created on first use and then reused. */
function notify(): App {
  if (notifyApp) return notifyApp;
  const existing = getApps().find((app) => app.name === 'notify');
  if (existing) return (notifyApp = existing);

  const { serviceAccount, emulatorProjectId } = config();
  notifyApp = serviceAccount
    ? initializeApp({ credential: cert(serviceAccount) }, 'notify')
    : initializeApp({ projectId: emulatorProjectId ?? 'demo-kitch-notify' }, 'notify');
  return notifyApp;
}

const db = () => getFirestore(notify());

/** The parts of [AppDeps] backed by the kitch-notify Firebase project. */
export type FirebaseDeps = Omit<AppDeps, 'content' | 'push' | 'now' | 'cronSecret'>;

/**
 * Real dependencies: Firebase Auth for tokens, Firestore for the allowlist,
 * campaigns and templates.
 */
export function firebaseDeps(): FirebaseDeps {
  return {
    isBootstrapAdmin: (email) => config().bootstrapAdmins.has(email),
    bootstrapAdminEmails: () => [...config().bootstrapAdmins],
    campaigns: firestoreCampaigns(db),
    templates: firestoreTemplates(db),
    team: firestoreTeam(db),

    async verifyIdToken(token) {
      const decoded = await getAuth(notify()).verifyIdToken(token, true);
      return {
        uid: decoded.uid,
        email: decoded.email,
        emailVerified: decoded.email_verified === true,
        provider: decoded.firebase.sign_in_provider,
        name: typeof decoded['name'] === 'string' ? decoded['name'] : undefined,
        picture: decoded.picture,
      };
    },

    async findMember(email): Promise<MemberRecord | null> {
      const snap = await db()
        .collection('members')
        .doc(email)
        .get();
      if (!snap.exists) return null;
      const parsed = MemberDoc.safeParse(snap.data());
      if (!parsed.success) {
        console.warn('[members] invalid allowlist entry ignored');
        return null;
      }
      return parsed.data;
    },
  };
}
