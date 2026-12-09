import { generateKeyPairSync } from 'node:crypto';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

import { afterAll, describe, expect, it } from 'vitest';

import { ConfigError } from '../../api/_lib/env.js';
import {
  buildFcmMessage,
  campaignAnalyticsLabel,
  KITCH_AUDIENCES,
  TEST_ANALYTICS_LABEL,
} from '../../api/_lib/notification/fcm-message.js';
import {
  createFcmSender,
  readSenderKeyPath,
  readSenderKeySource,
} from '../../api/_lib/notification/fcm-sender.js';
import { buildNotificationData } from '../../api/_lib/notification/tap-target.js';

describe('buildFcmMessage', () => {
  it('sends to every production user with the app channel and icon', () => {
    const message = buildFcmMessage({
      target: KITCH_AUDIENCES.production,
      content: {
        title: 'Ramadan picks',
        body: 'Try this tonight',
        imageUrl: 'https://gokitch.com/a.jpg',
      },
      data: buildNotificationData({
        kind: 'recipe',
        en: { id: '27795' },
        ar: { id: '27796' },
      }),
      campaignId: 'c1',
    });

    expect(message).toEqual({
      condition: "'all_ios_users' in topics || 'all_android_users' in topics",
      notification: {
        title: 'Ramadan picks',
        body: 'Try this tonight',
        imageUrl: 'https://gokitch.com/a.jpg',
      },
      data: {
        type: 'recipe',
        recipeId_en: '27795',
        recipeId_ar: '27796',
        recipeId: '27795',
        campaignId: 'c1',
      },
      android: {
        priority: 'high',
        notification: {
          channelId: 'high_importance_channel',
          icon: 'ic_stat_ic_notification',
          imageUrl: 'https://gokitch.com/a.jpg',
        },
      },
      apns: { payload: { aps: { sound: 'default' } } },
    });
  });

  it('home sends no data and no image', () => {
    const message = buildFcmMessage({
      target: KITCH_AUDIENCES.staging,
      content: { title: 'Hi', body: 'There' },
      data: buildNotificationData({ kind: 'home' }),
    });

    expect(message).toMatchObject({ topic: 'kitch-staging', data: {} });
    expect(message.notification).toEqual({ title: 'Hi', body: 'There' });
    expect(message).not.toHaveProperty('fcmOptions');
  });

  it('labels a message for the Firebase console Reports tab', () => {
    const message = buildFcmMessage({
      target: KITCH_AUDIENCES.production,
      content: { title: 'Hi', body: 'There' },
      data: {},
      analyticsLabel: campaignAnalyticsLabel('22a939ab-159f-48dc-92f6-87fa58b6154c'),
    });

    expect(message.fcmOptions).toEqual({ analyticsLabel: 'kitch-notify-22a939ab' });
  });

  it('keeps every label inside FCM\'s format', () => {
    const format = /^[a-zA-Z0-9-_.~%]{1,50}$/;
    expect(campaignAnalyticsLabel('22a939ab-159f-48dc-92f6-87fa58b6154c')).toMatch(format);
    expect(campaignAnalyticsLabel('a b/c:d')).toMatch(format);
    expect(TEST_ANALYTICS_LABEL).toMatch(format);
  });
});

describe('createFcmSender', () => {
  const dir = mkdtempSync(join(tmpdir(), 'kitch-fcm-'));
  afterAll(() => rmSync(dir, { recursive: true, force: true }));

  const { privateKey } = generateKeyPairSync('rsa', {
    modulusLength: 2048,
    privateKeyEncoding: { type: 'pkcs8', format: 'pem' },
    publicKeyEncoding: { type: 'spki', format: 'pem' },
  });
  const keyFile = (name: string, contents: unknown) => {
    const path = join(dir, name);
    writeFileSync(path, typeof contents === 'string' ? contents : JSON.stringify(contents));
    return { from: 'file', path } as const;
  };
  const keySecret = (contents: unknown) => {
    const text = typeof contents === 'string' ? contents : JSON.stringify(contents);
    return { from: 'secret', base64: Buffer.from(text).toString('base64') } as const;
  };
  const account = (projectId: string) => ({
    type: 'service_account',
    project_id: projectId,
    private_key_id: 'test-key-id',
    private_key: privateKey,
    client_email: `sender@${projectId}.iam.gserviceaccount.com`,
  });

  it('reads the path from GOOGLE_APPLICATION_CREDENTIALS only', () => {
    expect(() => readSenderKeyPath({})).toThrow(ConfigError);
    expect(readSenderKeyPath({ GOOGLE_APPLICATION_CREDENTIALS: '/keys/k.json' })).toBe(
      '/keys/k.json',
    );
  });

  it('takes the key from the FIREBASE_SA_KITCH secret or the file path, never both', () => {
    expect(readSenderKeySource({ FIREBASE_SA_KITCH: ' abc= ' })).toEqual({
      from: 'secret',
      base64: 'abc=',
    });
    expect(readSenderKeySource({ GOOGLE_APPLICATION_CREDENTIALS: '/keys/k.json' })).toEqual({
      from: 'file',
      path: '/keys/k.json',
    });
    expect(() => readSenderKeySource({})).toThrow(ConfigError);
    expect(() =>
      readSenderKeySource({ FIREBASE_SA_KITCH: 'abc=', GOOGLE_APPLICATION_CREDENTIALS: '/k.json' }),
    ).toThrow('not both');
  });

  it('loads a Kitch app key without calling Google', () => {
    const sender = createFcmSender(keyFile('staging.json', account('kitch-staging-f359e')));

    expect(sender.projectId).toBe('kitch-staging-f359e');
    expect(sender.clientEmail).toBe('sender@kitch-staging-f359e.iam.gserviceaccount.com');
  });

  it('loads a Kitch app key from the base64 secret', () => {
    const sender = createFcmSender(keySecret(account('kitch-app-30fd7')));

    expect(sender.projectId).toBe('kitch-app-30fd7');
  });

  it('refuses a key for another project', () => {
    expect(() => createFcmSender(keyFile('other.json', account('kitch-notify')))).toThrow(
      'not a service account key for a Kitch app project',
    );
    expect(() => createFcmSender(keySecret(account('kitch-notify')))).toThrow(
      'not a service account key for a Kitch app project',
    );
  });

  it('explains a secret that holds raw JSON instead of base64', () => {
    const raw = { from: 'secret', base64: JSON.stringify(account('kitch-app-30fd7')) } as const;

    expect(() => createFcmSender(raw)).toThrow('set the base64 of the key file');
  });

  it('never puts the key contents in its errors', () => {
    const sources = [
      keyFile('broken.json', `{"private_key": "TOP-SECRET-VALUE"`),
      { from: 'file', path: join(dir, 'missing.json') } as const,
      keySecret(`{"private_key": "TOP-SECRET-VALUE"`),
      { from: 'secret', base64: '{"private_key": "TOP-SECRET-VALUE"}' } as const,
    ];

    for (const source of sources) {
      try {
        createFcmSender(source);
        expect.unreachable();
      } catch (error) {
        expect(error).toBeInstanceOf(ConfigError);
        expect(String(error)).not.toContain('TOP-SECRET');
      }
    }
  });
});
