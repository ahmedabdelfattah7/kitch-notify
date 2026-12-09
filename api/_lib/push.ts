import type { Message } from 'firebase-admin/messaging';

import { readPushMode } from './env.js';
import { createFcmSender, readSenderKeySource, type FcmSender } from './notification/fcm-sender.js';
import type { PushService } from './types.js';

/** A send that failed; [code] is safe to return and store. */
export class PushError extends Error {
  override name = 'PushError';
  constructor(readonly code: 'push_failed' | 'token_not_registered' | 'push_not_configured') {
    super(code);
  }
}

const TOKEN_GONE = new Set(['registration-token-not-registered', 'invalid-registration-token']);

/** Maps a Firebase Admin messaging error to a safe code. Reads `code` only. */
export function pushErrorCode(err: unknown): PushError['code'] {
  if (err instanceof PushError) return err.code;
  const raw =
    typeof err === 'object' && err !== null && 'code' in err ? String(err.code) : '';
  return TOKEN_GONE.has(raw.replace(/^messaging\//, '')) ? 'token_not_registered' : 'push_failed';
}

/**
 * Sends through the Kitch app project whose key is in FIREBASE_SA_KITCH (Vercel)
 * or at the GOOGLE_APPLICATION_CREDENTIALS path (local). The key loads on first
 * use; until it loads, [PushService.ready] is false. In dry-run mode every send
 * passes FCM's `dryRun`.
 */
export function livePush(env: NodeJS.ProcessEnv = process.env): PushService {
  const mode = readPushMode(env);
  let sender: FcmSender | null = null;
  let warned = false;

  const load = (): FcmSender | null => {
    if (sender) return sender;
    try {
      sender = createFcmSender(readSenderKeySource(env));
    } catch (err) {
      if (!warned) {
        // ConfigError messages never include the key's contents.
        console.warn('[push] key not loaded:', err instanceof Error ? err.message : 'unknown');
        warned = true;
      }
    }
    return sender;
  };

  return {
    mode,
    ready: () => load() !== null,
    async send(message: Message) {
      const loaded = load();
      if (!loaded) throw new PushError('push_not_configured');
      try {
        return await loaded.send(message, { dryRun: mode === 'dry_run' });
      } catch (err) {
        const code = pushErrorCode(err);
        // The code only: messages can carry tokens or message text.
        const raw = typeof err === 'object' && err !== null && 'code' in err ? String(err.code) : 'unknown';
        console.warn('[push] send failed:', raw);
        throw new PushError(code);
      }
    },
  };
}
