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
 * The Kitch service account key's path, from GOOGLE_APPLICATION_CREDENTIALS.
 * The key is only ever loaded from that file: never from the repo, the app
 * bundle or a hard-coded value.
 */
export function readSenderKeyPath(env: NodeJS.ProcessEnv = process.env): string {
  const raw = env['GOOGLE_APPLICATION_CREDENTIALS']?.trim();
  if (!raw) throw new ConfigError('GOOGLE_APPLICATION_CREDENTIALS is not set');
  return resolve(raw);
}

/**
 * Loads the key at [keyPath] and returns a sender for its project. Errors
 * never include the file's contents.
 */
export function createFcmSender(keyPath: string): FcmSender {
  let text: string;
  try {
    text = readFileSync(keyPath, 'utf8');
  } catch {
    throw new ConfigError('The service account key file cannot be read');
  }
  let json: unknown;
  try {
    json = JSON.parse(text);
  } catch {
    throw new ConfigError('The service account key file is not JSON');
  }
  const parsed = ServiceAccountKey.safeParse(json);
  if (!parsed.success) {
    throw new ConfigError(
      'The key file is not a service account key for a Kitch app project',
    );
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
