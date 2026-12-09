import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

import { cert, getApps, initializeApp } from 'firebase-admin/app';
import { getMessaging, type Message } from 'firebase-admin/messaging';
import { z } from 'zod';

import { ConfigError } from '../env.js';

/** The Kitch app's Firebase projects; a key for any other project is refused. */
export const KITCH_PROJECTS = ['kitch-app-30fd7', 'kitch-staging-f359e'] as const;
export type KitchProject = (typeof KITCH_PROJECTS)[number];

const ServiceAccountKey = z.object({
  type: z.literal('service_account'),
  project_id: z.enum(KITCH_PROJECTS),
  client_email: z.email(),
  private_key: z.string().startsWith('-----BEGIN PRIVATE KEY-----'),
});

/** Sends pushes to one Kitch app project. */
export type FcmSender = {
  readonly projectId: KitchProject;
  /** The service account, for logs. Not a secret. */
  readonly clientEmail: string;
  /** Asks Google for an access token, which proves the key is valid. Sends nothing. */
  verifyKey(): Promise<void>;
  /**
   * Sends [message] and returns FCM's message id. With `dryRun`, FCM checks
   * the message and the key's permission and delivers nothing. There is no
   * default: every caller says which one it means.
   */
  send(message: Message, options: { dryRun: boolean }): Promise<string>;
};

/**
 * Where the Kitch service account key comes from: on Vercel, the base64 of the
 * key file in the FIREBASE_SA_KITCH secret; on a developer machine, a file
 * whose path is in GOOGLE_APPLICATION_CREDENTIALS. Never the repo, the app
 * bundle or a hard-coded value.
 */
export type SenderKeySource =
  | { readonly from: 'secret'; readonly base64: string }
  | { readonly from: 'file'; readonly path: string };

/** Reads which key source is configured. Setting both is refused. */
export function readSenderKeySource(env: NodeJS.ProcessEnv = process.env): SenderKeySource {
  const secret = env['FIREBASE_SA_KITCH']?.trim();
  const path = env['GOOGLE_APPLICATION_CREDENTIALS']?.trim();
  if (secret && path) {
    throw new ConfigError('Set FIREBASE_SA_KITCH or GOOGLE_APPLICATION_CREDENTIALS, not both');
  }
  if (secret) return { from: 'secret', base64: secret };
  if (path) return { from: 'file', path: resolve(path) };
  throw new ConfigError(
    'No push key: set FIREBASE_SA_KITCH (Vercel) or GOOGLE_APPLICATION_CREDENTIALS (local)',
  );
}

/** The key file's path from GOOGLE_APPLICATION_CREDENTIALS, for local checks. */
export function readSenderKeyPath(env: NodeJS.ProcessEnv = process.env): string {
  const raw = env['GOOGLE_APPLICATION_CREDENTIALS']?.trim();
  if (!raw) throw new ConfigError('GOOGLE_APPLICATION_CREDENTIALS is not set');
  return resolve(raw);
}

/** Errors never include the key's contents. */
function readKeyJson(source: SenderKeySource): unknown {
  if (source.from === 'secret') {
    if (source.base64.startsWith('{')) {
      throw new ConfigError('FIREBASE_SA_KITCH holds raw JSON; set the base64 of the key file');
    }
    try {
      return JSON.parse(Buffer.from(source.base64, 'base64').toString('utf8'));
    } catch {
      throw new ConfigError('FIREBASE_SA_KITCH is not base64 JSON');
    }
  }
  let text: string;
  try {
    text = readFileSync(source.path, 'utf8');
  } catch {
    throw new ConfigError('The service account key file cannot be read');
  }
  try {
    return JSON.parse(text);
  } catch {
    throw new ConfigError('The service account key file is not JSON');
  }
}

/**
 * Loads the key from [source] and returns a sender for its project. Errors
 * never include the key's contents.
 */
export function createFcmSender(source: SenderKeySource): FcmSender {
  const parsed = ServiceAccountKey.safeParse(readKeyJson(source));
  if (!parsed.success) {
    throw new ConfigError('The key is not a service account key for a Kitch app project');
  }

  const { project_id: projectId, client_email: clientEmail, private_key } = parsed.data;
  const credential = cert({ projectId, clientEmail, privateKey: private_key });
  const name = `kitch-fcm-${projectId}`;
  const app =
    getApps().find((existing) => existing.name === name) ??
    initializeApp({ credential, projectId }, name);

  return {
    projectId,
    clientEmail,
    async verifyKey() {
      await credential.getAccessToken();
    },
    send: (message, { dryRun }) => getMessaging(app).send(message, dryRun),
  };
}
