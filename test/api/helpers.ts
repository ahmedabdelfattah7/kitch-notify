import type { Message } from 'firebase-admin/messaging';

import type { ContentItem, ContentSource } from '../../api/_lib/content/types.js';
import { PushError } from '../../api/_lib/push.js';
import type {
  AppDeps,
  CampaignRecord,
  CampaignStore,
  MemberRecord,
  PushMode,
  PushService,
  TeamRecord,
  TeamStore,
  TemplateRecord,
  TemplateStore,
  VerifiedUser,
} from '../../api/_lib/types.js';

export const googleUser: VerifiedUser = {
  uid: 'uid-1',
  email: 'Sara@GoKitch.com',
  emailVerified: true,
  provider: 'google.com',
  name: 'Sara Ali',
  picture: 'https://lh3.googleusercontent.com/a/photo',
};

/** A settable clock. */
export function fakeClock(start = '2026-12-09T10:00:00.000Z') {
  let current = new Date(start);
  return {
    now: () => new Date(current),
    set(iso: string) {
      current = new Date(iso);
    },
    advance(ms: number) {
      current = new Date(current.getTime() + ms);
    },
  };
}

/** Records every message; fails or refuses on demand. Never touches FCM. */
export function fakePush(options: { mode?: PushMode; ready?: boolean } = {}) {
  const sent: Message[] = [];
  const push = {
    mode: options.mode ?? ('dry_run' as PushMode),
    isReady: options.ready ?? true,
    /** Set to make the next sends fail with this error. */
    failWith: null as unknown,
    sent,
    ready() {
      return push.isReady;
    },
    async send(message: Message) {
      if (!push.isReady) throw new PushError('push_not_configured');
      if (push.failWith) throw push.failWith;
      sent.push(message);
      return `projects/kitch-app-30fd7/messages/${sent.length}`;
    },
  };
  return push satisfies PushService;
}

const copy = <T>(value: T): T => structuredClone(value);

export function memoryCampaigns(): CampaignStore & { docs: Map<string, CampaignRecord> } {
  const docs = new Map<string, CampaignRecord>();
  const all = () => [...docs.values()].map(copy);
  return {
    docs,
    async create(campaign) {
      if (docs.has(campaign.id)) return false;
      docs.set(campaign.id, copy(campaign));
      return true;
    },
    async get(id) {
      const found = docs.get(id);
      return found ? copy(found) : null;
    },
    async update(id, patch) {
      const found = docs.get(id);
      if (!found) throw new Error('no document to update');
      docs.set(id, { ...found, ...copy(patch) });
    },
    async transition(id, from, patch) {
      const found = docs.get(id);
      if (!found) return 'not_found';
      if (found.status !== from) return 'conflict';
      const next = { ...found, ...copy(patch) };
      docs.set(id, next);
      return copy(next);
    },
    async page(limit, cursor) {
      return all()
        .sort((a, b) => b.createdAt.localeCompare(a.createdAt) || b.id.localeCompare(a.id))
        .filter(
          (c) =>
            !cursor ||
            c.createdAt < cursor.createdAt ||
            (c.createdAt === cursor.createdAt && c.id < cursor.id),
        )
        .slice(0, limit);
    },
    async scheduled() {
      return all().filter((c) => c.status === 'scheduled');
    },
    async sending() {
      return all().filter((c) => c.status === 'sending');
    },
    async createdSince(since) {
      return all().filter((c) => c.createdAt >= since);
    },
    async sentSince(since) {
      return all().filter((c) => c.sentAt !== null && c.sentAt >= since);
    },
  };
}

export function memoryTemplates(): TemplateStore & { docs: Map<string, TemplateRecord> } {
  const docs = new Map<string, TemplateRecord>();
  return {
    docs,
    async list() {
      return [...docs.values()].map(copy);
    },
    async get(id) {
      const found = docs.get(id);
      return found ? copy(found) : null;
    },
    async create(template) {
      if (docs.has(template.id)) return false;
      docs.set(template.id, copy(template));
      return true;
    },
    async replace(template) {
      if (!docs.has(template.id)) return false;
      docs.set(template.id, copy(template));
      return true;
    },
    async delete(id) {
      return docs.delete(id);
    },
  };
}

/** The allowlist, shared with `findMember`. */
export function memoryTeam(members: Record<string, MemberRecord>): TeamStore {
  return {
    async list() {
      return Object.entries(members).map(([email, record]) => ({ ...copy(record), email }) as TeamRecord);
    },
    async put(record) {
      const { email, ...fields } = record;
      members[email] = copy(fields);
    },
    async delete(email) {
      if (!(email in members)) return false;
      delete members[email];
      return true;
    },
  };
}

export type FakeDeps = AppDeps & {
  campaigns: ReturnType<typeof memoryCampaigns>;
  templates: ReturnType<typeof memoryTemplates>;
  push: ReturnType<typeof fakePush>;
  clock: ReturnType<typeof fakeClock>;
};

export function fakeDeps(overrides: {
  user?: VerifiedUser | Error;
  members?: Record<string, MemberRecord>;
  bootstrapAdmins?: string[];
  content?: ContentSource;
  push?: ReturnType<typeof fakePush>;
  cronSecret?: string | null;
} = {}): FakeDeps {
  const user = overrides.user ?? googleUser;
  const members = overrides.members ?? {};
  const admins = new Set(overrides.bootstrapAdmins ?? []);
  const clock = fakeClock();
  return {
    async verifyIdToken(token) {
      if (token !== 'good-token') throw Object.assign(new Error('bad'), { code: 'auth/argument-error' });
      if (user instanceof Error) throw user;
      return user;
    },
    async findMember(email) {
      return members[email] ?? null;
    },
    isBootstrapAdmin: (email) => admins.has(email),
    bootstrapAdminEmails: () => [...admins],
    content: overrides.content ?? fakeContent(),
    campaigns: memoryCampaigns(),
    templates: memoryTemplates(),
    team: memoryTeam(members),
    push: overrides.push ?? fakePush(),
    clock,
    now: clock.now,
    cronSecret: overrides.cronSecret === undefined ? 'cron-secret' : overrides.cronSecret,
  };
}

export const authed = { headers: { Authorization: 'Bearer good-token' } };


export const recipeEn: ContentItem = {
  id: '25601',
  title: 'Swedish Chicken Meatballs',
  imageUrl: 'https://gokitch.com/wp-content/uploads/meatballs-150x150.jpg',
  taxonomy: null,
};
export const recipeAr: ContentItem = {
  id: '25627',
  title: 'كفتة الدجاج بالصوص السويدي',
  imageUrl: null,
  taxonomy: null,
};

/** Records calls and answers with fixed recipes. */
export function fakeContent(): ContentSource & { calls: unknown[][] } {
  const calls: unknown[][] = [];
  return {
    calls,
    async search(...args) {
      calls.push(['search', ...args]);
      return [recipeEn];
    },
    async pair(...args) {
      calls.push(['pair', ...args]);
      return { en: recipeEn, ar: recipeAr };
    },
  };
}
