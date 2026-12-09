import { describe, expect, it } from 'vitest';

import { ConfigError, readConfig } from '../../api/_lib/env.js';

const sa = Buffer.from(JSON.stringify({ project_id: 'kitch-notify' })).toString('base64');

describe('readConfig', () => {
  it('parses the service account and normalises bootstrap admins', () => {
    const config = readConfig({
      FIREBASE_SA_NOTIFY: sa,
      BOOTSTRAP_ADMIN_EMAILS: ' Sara@GoKitch.com, ,omar@gokitch.com ',
    });
    expect(config.serviceAccount).toEqual({ project_id: 'kitch-notify' });
    expect([...config.bootstrapAdmins]).toEqual(['sara@gokitch.com', 'omar@gokitch.com']);
  });

  it('requires a service account outside the emulators', () => {
    expect(() => readConfig({})).toThrow(ConfigError);
    expect(() => readConfig({ FIREBASE_SA_NOTIFY: '%%%' })).toThrow(ConfigError);
  });

  it('refuses emulator mode on Vercel', () => {
    expect(() =>
      readConfig({ FIREBASE_AUTH_EMULATOR_HOST: '127.0.0.1:9099', VERCEL_ENV: 'preview' }),
    ).toThrow(ConfigError);
  });

  it('uses the demo project with the emulators', () => {
    const config = readConfig({ FIREBASE_AUTH_EMULATOR_HOST: '127.0.0.1:9099' });
    expect(config.serviceAccount).toBeNull();
    expect(config.emulatorProjectId).toBe('demo-kitch-notify');
  });
});
