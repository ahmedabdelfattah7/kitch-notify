import { describe, expect, it } from 'vitest';

import { createApp } from '../../api/_lib/app.js';
import { authed, fakeDeps, googleUser } from './helpers.js';

describe('GET /api/health', () => {
  it('answers without auth', async () => {
    const res = await createApp(fakeDeps()).request('/api/health');
    expect(res.status).toBe(200);
    expect(await res.json()).toEqual({ ok: true });
    expect(res.headers.get('Cache-Control')).toBe('no-store');
  });
});

describe('GET /api/me', () => {
  it('rejects a request without a token', async () => {
    const res = await createApp(fakeDeps()).request('/api/me');
    expect(res.status).toBe(401);
    expect(await res.json()).toEqual({ error: 'unauthorized' });
  });

  it('rejects an invalid token', async () => {
    const res = await createApp(fakeDeps()).request('/api/me', {
      headers: { Authorization: 'Bearer forged' },
    });
    expect(res.status).toBe(401);
  });

  it('rejects an unverified email', async () => {
    const app = createApp(fakeDeps({ user: { ...googleUser, emailVerified: false } }));
    expect((await app.request('/api/me', authed)).status).toBe(401);
  });

  it('rejects accounts that did not sign in with Google', async () => {
    const app = createApp(fakeDeps({ user: { ...googleUser, provider: 'password' } }));
    expect((await app.request('/api/me', authed)).status).toBe(401);
  });

  it('answers 403 not_member for a Google account off the list', async () => {
    const res = await createApp(fakeDeps()).request('/api/me', authed);
    expect(res.status).toBe(403);
    expect(await res.json()).toEqual({ error: 'not_member' });
  });

  it('answers 403 for a disabled member', async () => {
    const app = createApp(
      fakeDeps({ members: { 'sara@gokitch.com': { role: 'sender', disabled: true } } }),
    );
    expect((await app.request('/api/me', authed)).status).toBe(403);
  });

  it('returns the member, matching the email case-insensitively', async () => {
    const app = createApp(
      fakeDeps({ members: { 'sara@gokitch.com': { role: 'sender', name: 'Sara' } } }),
    );
    const res = await app.request('/api/me', authed);
    expect(res.status).toBe(200);
    expect(await res.json()).toEqual({
      email: 'sara@gokitch.com',
      name: 'Sara',
      photoUrl: 'https://lh3.googleusercontent.com/a/photo',
      role: 'sender',
      push: { mode: 'dry_run', ready: true },
    });
  });

  it('treats bootstrap admins as admins without an allowlist entry', async () => {
    const app = createApp(fakeDeps({ bootstrapAdmins: ['sara@gokitch.com'] }));
    const res = await app.request('/api/me', authed);
    expect(res.status).toBe(200);
    expect(await res.json()).toMatchObject({ role: 'admin', name: 'Sara Ali' });
  });

  it('hides internal errors', async () => {
    const deps = fakeDeps();
    deps.findMember = async () => {
      throw new Error('firestore exploded with secrets');
    };
    const res = await createApp(deps).request('/api/me', authed);
    expect(res.status).toBe(500);
    expect(await res.json()).toEqual({ error: 'internal' });
  });
});

describe('unknown routes', () => {
  it('answers JSON 404', async () => {
    const res = await createApp(fakeDeps()).request('/api/nope');
    expect(res.status).toBe(404);
    expect(await res.json()).toEqual({ error: 'not_found' });
  });
});
