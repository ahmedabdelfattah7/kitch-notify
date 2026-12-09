import { FieldPath, type Firestore } from 'firebase-admin/firestore';

import type {
  CampaignRecord,
  CampaignStore,
  TeamRecord,
  TeamStore,
  TemplateRecord,
  TemplateStore,
} from './types.js';

/** gRPC status codes Firestore reports. */
const ALREADY_EXISTS = 6;
const NOT_FOUND = 5;

const statusCode = (err: unknown) =>
  typeof err === 'object' && err !== null && 'code' in err ? err.code : undefined;

/** Firestore rejects `undefined`; records are plain JSON, so drop it. */
const plain = <T>(value: T): T => JSON.parse(JSON.stringify(value)) as T;

/** Writes [data] unless the document exists; false when it does. */
async function createIfAbsent(
  ref: FirebaseFirestore.DocumentReference,
  data: object,
): Promise<boolean> {
  try {
    await ref.create(plain(data));
    return true;
  } catch (err) {
    if (statusCode(err) === ALREADY_EXISTS) return false;
    throw err;
  }
}

/** Deletes the document; false when there was none. */
async function deleteIfPresent(ref: FirebaseFirestore.DocumentReference): Promise<boolean> {
  try {
    await ref.delete({ exists: true });
    return true;
  } catch (err) {
    if (statusCode(err) === NOT_FOUND) return false;
    throw err;
  }
}

const campaignOf = (snap: FirebaseFirestore.DocumentSnapshot) =>
  ({ ...snap.data(), id: snap.id }) as CampaignRecord;

/**
 * `campaigns/{id}`. Every query uses one field only (single-field indexes,
 * created automatically), so the project needs no composite indexes.
 */
export function firestoreCampaigns(db: () => Firestore): CampaignStore {
  const col = () => db().collection('campaigns');
  return {
    create: (campaign) => createIfAbsent(col().doc(campaign.id), campaign),

    async get(id) {
      const snap = await col().doc(id).get();
      return snap.exists ? campaignOf(snap) : null;
    },

    async update(id, patch) {
      await col().doc(id).update(plain(patch));
    },

    transition: (id, from, patch) =>
      db().runTransaction(async (tx) => {
        const ref = col().doc(id);
        const snap = await tx.get(ref);
        if (!snap.exists) return 'not_found' as const;
        const current = campaignOf(snap);
        if (current.status !== from) return 'conflict' as const;
        tx.update(ref, plain(patch));
        return { ...current, ...patch };
      }),

    async page(limit, cursor) {
      let query = col()
        .orderBy('createdAt', 'desc')
        .orderBy(FieldPath.documentId(), 'desc')
        .limit(limit);
      if (cursor) query = query.startAfter(cursor.createdAt, cursor.id);
      return (await query.get()).docs.map(campaignOf);
    },

    async scheduled() {
      return (await col().where('status', '==', 'scheduled').get()).docs.map(campaignOf);
    },

    async sending() {
      return (await col().where('status', '==', 'sending').get()).docs.map(campaignOf);
    },

    async createdSince(since) {
      return (await col().where('createdAt', '>=', since).get()).docs.map(campaignOf);
    },

    async sentSince(since) {
      return (await col().where('sentAt', '>=', since).get()).docs.map(campaignOf);
    },
  };
}

/** `templates/{id}`. */
export function firestoreTemplates(db: () => Firestore): TemplateStore {
  const col = () => db().collection('templates');
  const templateOf = (snap: FirebaseFirestore.DocumentSnapshot) =>
    ({ ...snap.data(), id: snap.id }) as TemplateRecord;
  return {
    async list() {
      return (await col().get()).docs.map(templateOf);
    },
    async get(id) {
      const snap = await col().doc(id).get();
      return snap.exists ? templateOf(snap) : null;
    },
    create: (template) => createIfAbsent(col().doc(template.id), template),
    replace: (template) =>
      db().runTransaction(async (tx) => {
        const ref = col().doc(template.id);
        if (!(await tx.get(ref)).exists) return false;
        tx.set(ref, plain(template));
        return true;
      }),
    delete: (id) => deleteIfPresent(col().doc(id)),
  };
}

/** `members/{email}`: the allowlist. */
export function firestoreTeam(db: () => Firestore): TeamStore {
  const col = () => db().collection('members');
  return {
    async list() {
      return (await col().get()).docs.map(
        (snap) => ({ ...snap.data(), email: snap.id }) as TeamRecord,
      );
    },
    async put(record) {
      const { email, ...fields } = record;
      // A full overwrite also clears `disabled`.
      await col().doc(email).set(plain(fields));
    },
    delete: (email) => deleteIfPresent(col().doc(email)),
  };
}
