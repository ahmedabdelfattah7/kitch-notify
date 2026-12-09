import { describe, expect, it } from 'vitest';

import { createApp } from '../../api/_lib/app.js';
import type { TemplateRecord } from '../../api/_lib/types.js';
import { authed, fakeDeps } from './helpers.js';

const sender = { members: { 'sara@gokitch.com': { role: 'sender' as const } } };
const ID = '11111111-2222-4333-8444-555555555555';

const json = (method: string, body: unknown) => ({
  method,
  headers: { ...authed.headers, 'Content-Type': 'application/json' },
  body: JSON.stringify(body),
});

const draft = {
  name: '  Ramadan iftar  ',
  audience: 'all',
  target: { kind: 'chef', id: '77' },
  picked: { en: { id: '77', title: 'Heba Abo Elkheir', imageUrl: null, taxonomy: null } },
  content: { title: '', body: 'Iftar ideas from Heba' },
};

describe('templates', () => {
  it('needs a team member', async () => {
    expect((await createApp(fakeDeps()).request('/api/templates', authed)).status).toBe(403);
  });

  it('creates, lists, reads, updates and deletes', async () => {
    const deps = fakeDeps(sender);
    const app = createApp(deps);

    const created = await app.request('/api/templates', json('POST', { id: ID, ...draft }));
    expect(created.status).toBe(201);
    const { template } = (await created.json()) as { template: TemplateRecord };
    expect(template).toEqual({
      id: ID,
      name: 'Ramadan iftar',
      audience: 'all',
      target: { kind: 'chef', id: '77' },
      picked: { en: { id: '77', title: 'Heba Abo Elkheir', imageUrl: null, taxonomy: null }, ar: null },
      content: { title: '', body: 'Iftar ideas from Heba', imageUrl: null },
      createdAt: '2026-12-09T10:00:00.000Z',
      updatedAt: '2026-12-09T10:00:00.000Z',
      updatedBy: { email: 'sara@gokitch.com', name: 'Sara Ali' },
    });

    expect((await app.request('/api/templates', json('POST', { id: ID, ...draft }))).status).toBe(409);
    expect(await (await app.request(`/api/templates/${ID}`, authed)).json()).toEqual({ template });

    deps.clock.advance(60_000);
    const updated = await app.request(
      `/api/templates/${ID}`,
      json('PUT', { ...draft, name: 'Iftar', audience: 'ios' }),
    );
    expect(updated.status).toBe(200);
    expect(((await updated.json()) as { template: TemplateRecord }).template).toMatchObject({
      name: 'Iftar',
      audience: 'ios',
      createdAt: '2026-12-09T10:00:00.000Z',
      updatedAt: '2026-12-09T10:01:00.000Z',
    });

    const deleted = await app.request(`/api/templates/${ID}`, { method: 'DELETE', ...authed });
    expect(await deleted.json()).toEqual({ ok: true });
    expect((await app.request(`/api/templates/${ID}`, authed)).status).toBe(404);
    expect((await app.request(`/api/templates/${ID}`, { method: 'DELETE', ...authed })).status).toBe(404);
    expect((await app.request(`/api/templates/${ID}`, json('PUT', draft))).status).toBe(404);
  });

  it('lists the most recently updated first', async () => {
    const deps = fakeDeps(sender);
    const app = createApp(deps);
    const other = ID.replace('5555', '6666');
    await app.request('/api/templates', json('POST', { id: ID, ...draft }));
    deps.clock.advance(60_000);
    await app.request('/api/templates', json('POST', { id: other, ...draft, name: 'Second' }));
    const { items } = (await (await app.request('/api/templates', authed)).json()) as {
      items: TemplateRecord[];
    };
    expect(items.map((t) => t.name)).toEqual(['Second', 'Ramadan iftar']);
  });

  it.each([
    ['an empty name', { name: ' ' }],
    ['a long name', { name: 'x'.repeat(81) }],
    ['a bad audience', { audience: 'tv' }],
    ['a bad target', { target: { kind: 'recipe', en: { id: 'x' } } }],
    ['an http image', { content: { title: '', body: '', imageUrl: 'http://x.test/a.png' } }],
  ])('rejects %s', async (_, override) => {
    const app = createApp(fakeDeps(sender));
    const res = await app.request('/api/templates', json('POST', { id: ID, ...draft, ...override }));
    expect(res.status).toBe(400);
    expect(await res.json()).toEqual({ error: 'invalid_request' });
  });
});
