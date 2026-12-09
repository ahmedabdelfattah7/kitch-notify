import { describe, expect, it } from 'vitest';

import { readCronSecret, readPushMode } from '../../api/_lib/env.js';
import { livePush, PushError, pushErrorCode } from '../../api/_lib/push.js';

describe('push mode', () => {
  it('is live on the Vercel production deployment only', () => {
    expect(readPushMode({ VERCEL_ENV: 'production' })).toBe('live');
    expect(readPushMode({ VERCEL_ENV: 'preview' })).toBe('dry_run');
    expect(readPushMode({ VERCEL_ENV: 'development' })).toBe('dry_run');
    expect(readPushMode({})).toBe('dry_run');
  });

  it('lets KITCH_PUSH_LIVE override the default', () => {
    expect(readPushMode({ KITCH_PUSH_LIVE: 'true' })).toBe('live');
    expect(readPushMode({ VERCEL_ENV: 'production', KITCH_PUSH_LIVE: 'false' })).toBe('dry_run');
    expect(readPushMode({ VERCEL_ENV: 'production', KITCH_PUSH_LIVE: '0' })).toBe('live');
    expect(readPushMode({ KITCH_PUSH_LIVE: '1' })).toBe('dry_run');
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

  it('is not ready when the FIREBASE_SA_KITCH secret is not a key', () => {
    const notAKey = Buffer.from('{"type":"something-else"}').toString('base64');
    expect(livePush({ FIREBASE_SA_KITCH: notAKey }).ready()).toBe(false);
  });

  it('sends for real in production and in dry run elsewhere', () => {
    expect(livePush({ FIREBASE_SA_KITCH: 'x' }).mode).toBe('dry_run');
    expect(livePush({ FIREBASE_SA_KITCH: 'x', VERCEL_ENV: 'preview' }).mode).toBe('dry_run');
    expect(livePush({ FIREBASE_SA_KITCH: 'x', VERCEL_ENV: 'production' }).mode).toBe('live');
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
