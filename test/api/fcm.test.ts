import { generateKeyPairSync } from 'node:crypto';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

import { afterAll, describe, expect, it } from 'vitest';

import { ConfigError } from '../../api/_lib/env.js';
import { buildFcmMessage, KITCH_AUDIENCES } from '../../api/_lib/notification/fcm-message.js';
import { createFcmSender, readSenderKeyPath } from '../../api/_lib/notification/fcm-sender.js';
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
    return path;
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

  it('loads a Kitch app key without calling Google', () => {
    const sender = createFcmSender(keyFile('staging.json', account('kitch-staging-f359e')));

    expect(sender.projectId).toBe('kitch-staging-f359e');
    expect(sender.clientEmail).toBe('sender@kitch-staging-f359e.iam.gserviceaccount.com');
  });

  it('refuses a key for another project', () => {
    expect(() => createFcmSender(keyFile('other.json', account('kitch-notify')))).toThrow(
      'not a service account key for a Kitch app project',
    );
  });

  it('never puts the file contents in its errors', () => {
    const leaky = keyFile('broken.json', `{"private_key": "TOP-SECRET-VALUE"`);
    const missing = join(dir, 'missing.json');

    for (const path of [leaky, missing]) {
      try {
        createFcmSender(path);
        expect.unreachable();
      } catch (error) {
        expect(error).toBeInstanceOf(ConfigError);
        expect(String(error)).not.toContain('TOP-SECRET');
      }
    }
  });
});
