import type { Message } from 'firebase-admin/messaging';

import type { CategoryTaxonomy, ContentSource } from './content/types.js';
import type { TapTarget } from './notification/tap-target.js';

export type Role = 'admin' | 'sender';

/** The caller's identity from a verified Firebase ID token. */
export interface VerifiedUser {
  uid: string;
  email: string | undefined;
  emailVerified: boolean;
  /** `firebase.sign_in_provider`, e.g. `google.com`. */
  provider: string;
  name: string | undefined;
  picture: string | undefined;
}

/** A team allowlist entry (Firestore `members/{email}`). */
export interface MemberRecord {
  role: Role;
  name?: string | undefined;
  disabled?: boolean | undefined;
}

/** A caller who passed the token and allowlist checks. */
export interface Member {
  uid: string;
  email: string;
  name: string;
  photoUrl: string | null;
  role: Role;
}

/** Who did something, as shown in the dashboard. */
export interface Person {
  email: string;
  name: string;
}

export type Audience = 'all' | 'android' | 'ios';
export type CampaignStatus = 'scheduled' | 'sending' | 'sent' | 'failed' | 'cancelled';
/** `dry_run`: Firebase checks the message and the key, and delivers nothing. */
export type PushMode = 'live' | 'dry_run';

/** What the picker showed for one language; display only. */
export interface PickedItem {
  id: string;
  title: string;
  imageUrl: string | null;
  taxonomy: CategoryTaxonomy | null;
}
export interface Picked {
  en: PickedItem | null;
  ar: PickedItem | null;
}

export interface CampaignContent {
  title: string;
  body: string;
  imageUrl: string | null;
}

/** `campaigns/{id}`, and the API's `Campaign` shape (docs/API.md). */
export interface CampaignRecord {
  id: string;
  status: CampaignStatus;
  mode: PushMode;
  audience: Audience;
  target: TapTarget;
  picked: Picked;
  content: CampaignContent;
  data: Record<string, string>;
  sendAt: string | null;
  createdAt: string;
  createdBy: Person;
  sentAt: string | null;
  messageId: string | null;
  error: string | null;
  cancelledAt: string | null;
  cancelledBy: Person | null;
}

/** `templates/{id}`, and the API's `Template` shape. Title and body may be empty. */
export interface TemplateRecord {
  id: string;
  name: string;
  audience: Audience;
  target: TapTarget;
  picked: Picked;
  content: CampaignContent;
  createdAt: string;
  updatedAt: string;
  updatedBy: Person;
}

/** A `members/{email}` document with its email. */
export interface TeamRecord extends MemberRecord {
  email: string;
  addedAt?: string | undefined;
  addedBy?: Person | undefined;
}

/** A position in the history list (newest first). */
export interface HistoryCursor {
  createdAt: string;
  id: string;
}

export interface CampaignStore {
  /** Writes [campaign] unless its id exists; false when it does. */
  create(campaign: CampaignRecord): Promise<boolean>;
  get(id: string): Promise<CampaignRecord | null>;
  /** Changes fields of an existing campaign. */
  update(id: string, patch: Partial<CampaignRecord>): Promise<void>;
  /**
   * Applies [patch] only while the campaign's status is [from], atomically.
   * Returns the updated campaign, or why it didn't change.
   */
  transition(
    id: string,
    from: CampaignStatus,
    patch: Partial<CampaignRecord>,
  ): Promise<CampaignRecord | 'not_found' | 'conflict'>;
  /** Newest `createdAt` first (ties: id descending), after [cursor]. */
  page(limit: number, cursor: HistoryCursor | null): Promise<CampaignRecord[]>;
  /** Every campaign with status `scheduled`, in any order. */
  scheduled(): Promise<CampaignRecord[]>;
  /** Every campaign with status `sending`, in any order. */
  sending(): Promise<CampaignRecord[]>;
  /** Campaigns created at or after [since] (ISO), in any order. */
  createdSince(since: string): Promise<CampaignRecord[]>;
  /** Campaigns with `sentAt` at or after [since] (ISO), in any order. */
  sentSince(since: string): Promise<CampaignRecord[]>;
}

export interface TemplateStore {
  /** Every template, in any order. */
  list(): Promise<TemplateRecord[]>;
  get(id: string): Promise<TemplateRecord | null>;
  /** Writes [template] unless its id exists; false when it does. */
  create(template: TemplateRecord): Promise<boolean>;
  /** Overwrites an existing template; false when there is none. */
  replace(template: TemplateRecord): Promise<boolean>;
  /** False when there was none. */
  delete(id: string): Promise<boolean>;
}

export interface TeamStore {
  /** Every allowlist entry, disabled ones included, in any order. */
  list(): Promise<TeamRecord[]>;
  /** Creates or overwrites the entry for [record.email]; clears `disabled`. */
  put(record: TeamRecord): Promise<void>;
  /** False when there was none. */
  delete(email: string): Promise<boolean>;
}

/** Sends to the Kitch app's Firebase project. */
export interface PushService {
  readonly mode: PushMode;
  /** Whether the push key is configured and loads. */
  ready(): boolean;
  /** Returns FCM's message id; throws [PushError] (api/_lib/push.ts). */
  send(message: Message): Promise<string>;
}

/** Everything the API needs from the outside world, injectable for tests. */
export interface AppDeps {
  /** Verifies a Firebase ID token; throws when it is invalid or revoked. */
  verifyIdToken(token: string): Promise<VerifiedUser>;
  /** Looks up an allowlist entry by lower-cased email; null when absent. */
  findMember(email: string): Promise<MemberRecord | null>;
  /** Whether the email is an admin without an allowlist entry (setup). */
  isBootstrapAdmin(email: string): boolean;
  /** The admins from BOOTSTRAP_ADMIN_EMAILS, lower-cased. */
  bootstrapAdminEmails(): string[];
  /** Kitch content lookups for the "When tapped, open" picker. */
  content: ContentSource;
  campaigns: CampaignStore;
  templates: TemplateStore;
  team: TeamStore;
  push: PushService;
  now(): Date;
  /** The cron dispatch secret; null leaves the endpoint unavailable. */
  cronSecret: string | null;
}

export type ApiEnv = { Variables: { member: Member } };
