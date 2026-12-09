import { describe, expect, it } from 'vitest';

import { createApp } from '../../api/_lib/app.js';
import type { MemberRecord } from '../../api/_lib/types.js';
import { authed, fakeDeps } from './helpers.js';

const json = (method: string, body?: unknown) => ({
  method,
  headers: { ...authed.headers, 'Content-Type': 'application/json' },
  ...(body === undefined ? {} : { body: JSON.stringify(body) }),
});

function team(extra: Record<string, MemberRecord> = {}) {
  const members: Record<string, MemberRecord> = {
    'sara@gokitch.com': { role: 'admin', name: 'Sara' },
    'omar@gokitch.com': { role: 'sender' },
    'gone@gokitch.com': { role: 'sender', disabled: true },
    ...extra,
  };
  return { members, deps: fakeDeps({ members, bootstrapAdmins: ['owner@gokitch.com'] }) };
}

describe('members', () => {
  it('is for admins only', async () => {
    const deps = fakeDeps({ members: { 'sara@gokitch.com': { role: 'sender' } } });
    const res = await createApp(deps).request('/api/members', authed);
    expect(res.status).toBe(403);
    expect(await res.json()).toEqual({ error: 'forbidden' });
  });

  it('lists the team with bootstrap admins, by email', async () => {
    const { deps } = team();
    const res = await createApp(deps).request('/api/members', authed);
    expect(await res.json()).toEqual({
      items: [
        { email: 'omar@gokitch.com', name: null, role: 'sender', bootstrap: false, addedAt: null, addedBy: null },
        { email: 'owner@gokitch.com', name: null, role: 'admin', bootstrap: true, addedAt: null, addedBy: null },
        { email: 'sara@gokitch.com', name: 'Sara', role: 'admin', bootstrap: false, addedAt: null, addedBy: null },
      ],
    });
  });

  it('adds a member with a lower-cased email', async () => {
    const { deps, members } = team();
    const res = await createApp(deps).request(
      `/api/members/${encodeURIComponent('Nada@GoKitch.com')}`,
      json('PUT', { role: 'sender', name: ' Nada ' }),
    );
    expect(res.status).toBe(200);
    expect(await res.json()).toEqual({
      member: {
        email: 'nada@gokitch.com',
        name: 'Nada',
        role: 'sender',
        bootstrap: false,
        addedAt: '2026-12-09T10:00:00.000Z',
        addedBy: { email: 'sara@gokitch.com', name: 'Sara' },
      },
    });
    expect(members['nada@gokitch.com']).toMatchObject({ role: 'sender', name: 'Nada' });
  });

  it('changes a role and re-enables a disabled entry', async () => {
    const { deps, members } = team();
    const app = createApp(deps);
    await app.request('/api/members/omar@gokitch.com', json('PUT', { role: 'admin' }));
    expect(members['omar@gokitch.com']?.role).toBe('admin');
    await app.request('/api/members/gone@gokitch.com', json('PUT', { role: 'sender' }));
    expect(members['gone@gokitch.com']?.disabled).toBeUndefined();
  });

  it('removes a member', async () => {
    const { deps, members } = team();
    const res = await createApp(deps).request('/api/members/omar@gokitch.com', json('DELETE'));
    expect(await res.json()).toEqual({ ok: true });
    expect(members['omar@gokitch.com']).toBeUndefined();
  });

  it('refuses removing or demoting yourself and changing bootstrap admins', async () => {
    const { deps } = team();
    const app = createApp(deps);
    const self = await app.request('/api/members/sara@gokitch.com', json('DELETE'));
    expect(self.status).toBe(409);
    expect(await self.json()).toEqual({ error: 'cannot_remove_self' });
    const demote = await app.request('/api/members/sara@gokitch.com', json('PUT', { role: 'sender' }));
    expect(demote.status).toBe(409);
    expect(await demote.json()).toEqual({ error: 'cannot_change_self' });
    const boot = await app.request('/api/members/owner@gokitch.com', json('PUT', { role: 'sender' }));
    expect(boot.status).toBe(409);
    expect(await boot.json()).toEqual({ error: 'bootstrap_admin' });
    expect((await app.request('/api/members/owner@gokitch.com', json('DELETE'))).status).toBe(409);
  });

  it('rejects bad emails and roles', async () => {
    const { deps } = team();
    const app = createApp(deps);
    expect((await app.request('/api/members/not-an-email', json('PUT', { role: 'sender' }))).status).toBe(400);
    expect((await app.request('/api/members/a@b.co', json('PUT', { role: 'owner' }))).status).toBe(400);
  });
});
