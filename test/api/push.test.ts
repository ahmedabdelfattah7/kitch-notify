import { describe, expect, it } from 'vitest';

import { readCronSecret, readPushMode } from '../../api/_lib/env.js';
import { livePush, PushError, pushErrorCode } from '../../api/_lib/push.js';

describe('push mode', () => {
  it('is live only with KITCH_PUSH_LIVE=true', () => {
    expect(readPushMode({ KITCH_PUSH_LIVE: 'true' })).toBe('live');
    expect(readPushMode({ KITCH_PUSH_LIVE: '1' })).toBe('dry_run');
    expect(readPushMode({})).toBe('dry_run');
  });

  it('reads the cron secret', () => {
    expect(readCronSecret({ CRON_SECRET: ' s3cret ' })).toBe('s3cret');
    expect(readCronSecret({ CRON_SECRET: '  ' })).toBeNull();
    expect(readCronSecret({})).toBeNull();
  });
});

describe('livePush', () => {
  it('is not ready without a key, and refuses to send', async () => {
    const push = livePush({});
    expect(push.mode).toBe('dry_run');
    expect(push.ready()).toBe(false);
    await expect(push.send({ topic: 'kitch-testing' })).rejects.toEqual(
      new PushError('push_not_configured'),
    );
  });

  it('is not ready when the key file is missing', () => {
    expect(livePush({ GOOGLE_APPLICATION_CREDENTIALS: '/nonexistent/key.json' }).ready()).toBe(false);
  });
});

describe('pushErrorCode', () => {
  it('maps only safe codes', () => {
    expect(pushErrorCode({ code: 'messaging/registration-token-not-registered' })).toBe('token_not_registered');
    expect(pushErrorCode({ code: 'messaging/invalid-registration-token' })).toBe('token_not_registered');
    expect(pushErrorCode({ code: 'messaging/third-party-auth-error' })).toBe('push_failed');
    expect(pushErrorCode(new Error('x'))).toBe('push_failed');
    expect(pushErrorCode(new PushError('push_not_configured'))).toBe('push_not_configured');
  });
});
