import { describe, expect, it, vi } from 'vitest';

import { createApp } from '../../api/_lib/app.js';
import { decodeCursor, encodeCursor, RATE_LIMIT_PER_HOUR } from '../../api/_lib/campaigns.js';
import type { CampaignRecord } from '../../api/_lib/types.js';
import { authed, fakeDeps, fakePush, type FakeDeps } from './helpers.js';

const sender = { members: { 'sara@gokitch.com': { role: 'sender' as const } } };

let seq = 0;
/** A fresh UUID v4, deterministic per test run. */
const uuid = () => `00000000-0000-4000-8000-${String(++seq).padStart(12, '0')}`;

const send = (body: unknown, method = 'POST') => ({
  method,
  headers: { ...authed.headers, 'Content-Type': 'application/json' },
  body: JSON.stringify(body),
});

const recipeTarget = { kind: 'recipe', en: { id: '25601' }, ar: { id: '25627' } };
const content = { title: 'Meatballs tonight?', body: 'Swedish meatballs in 30 minutes.' };

function setup(deps: FakeDeps = fakeDeps(sender)) {
  return { deps, app: createApp(deps) };
}

async function create(app: ReturnType<typeof createApp>, extra: Record<string, unknown> = {}) {
  const res = await app.request(
    '/api/campaigns',
    send({ id: uuid(), audience: 'all', target: recipeTarget, content, ...extra }),
  );
  return { res, body: (await res.json()) as { campaign: CampaignRecord; error?: string } };
}

describe('POST /api/campaigns', () => {
  it('needs a team member', async () => {
    const { app } = setup(fakeDeps());
    const res = await app.request('/api/campaigns', send({}));
    expect(res.status).toBe(403);
  });

  it('sends now to every production user and records it', async () => {
    const { app, deps } = setup();
    const { res, body } = await create(app, {
      picked: { en: { id: '25601', title: 'Meatballs', imageUrl: null, taxonomy: null } },
      content: { ...content, imageUrl: 'https://gokitch.com/x.jpg' },
    });
    expect(res.status).toBe(201);
    const campaign = body.campaign;
    expect(campaign).toMatchObject({
      status: 'sent',
      mode: 'dry_run',
      audience: 'all',
      messageId: 'projects/kitch-app-30fd7/messages/1',
      sentAt: '2026-12-09T10:00:00.000Z',
      createdAt: '2026-12-09T10:00:00.000Z',
      createdBy: { email: 'sara@gokitch.com', name: 'Sara Ali' },
      sendAt: null,
      error: null,
      picked: { en: { id: '25601', title: 'Meatballs' }, ar: null },
      content: { ...content, imageUrl: 'https://gokitch.com/x.jpg' },
    });
    expect(campaign.data).toEqual({
      type: 'recipe',
      recipeId_en: '25601',
      recipeId_ar: '25627',
      recipeId: '25601',
      campaignId: campaign.id,
    });
    expect(deps.campaigns.docs.get(campaign.id)?.status).toBe('sent');

    const [message] = deps.push.sent;
    expect(message).toMatchObject({
      condition: "'all_ios_users' in topics || 'all_android_users' in topics",
      notification: { title: content.title, body: content.body, imageUrl: 'https://gokitch.com/x.jpg' },
      data: campaign.data,
      fcmOptions: { analyticsLabel: `kitch-notify-${campaign.id.slice(0, 8)}` },
    });
  });

  it('reports a delivered push as sent even when recording it fails', async () => {
    const { app, deps } = setup();
    let tries = 0;
    deps.campaigns.update = async () => {
      tries++;
      throw new Error('unavailable');
    };
    const error = vi.spyOn(console, 'error').mockImplementation(() => {});
    try {
      const { res, body } = await create(app);
      expect(res.status).toBe(201);
      expect(body.campaign.status).toBe('sent');
      expect(tries).toBe(2);
      expect(error).toHaveBeenCalledWith('[campaigns] outcome not recorded:', body.campaign.id, 'Error');
      // Left for the cron to mark interrupted; never sent twice.
      expect(deps.campaigns.docs.get(body.campaign.id)?.status).toBe('sending');
      expect(deps.push.sent).toHaveLength(1);
    } finally {
      error.mockRestore();
    }
  });

  it('records the outcome on the second try', async () => {
    const { app, deps } = setup();
    const update = deps.campaigns.update;
    let tries = 0;
    deps.campaigns.update = async (id, patch) => {
      if (++tries === 1) throw new Error('unavailable');
      return update(id, patch);
    };
    const { body } = await create(app);
    expect(deps.campaigns.docs.get(body.campaign.id)?.status).toBe('sent');
  });

  it.each([
    ['android', { topic: 'all_android_users' }],
    ['ios', { topic: 'all_ios_users' }],
  ])('targets the %s topic', async (audience, target) => {
    const { app, deps } = setup();
    await create(app, { audience });
    expect(deps.push.sent[0]).toMatchObject(target);
    expect(deps.push.sent[0]).not.toHaveProperty('condition');
  });

  it('schedules for later without sending', async () => {
    const { app, deps } = setup();
    const { res, body } = await create(app, { sendAt: '2026-12-09T14:30:00+02:00' });
    expect(res.status).toBe(201);
    expect(body.campaign).toMatchObject({
      status: 'scheduled',
      sendAt: '2026-12-09T12:30:00.000Z',
      messageId: null,
      sentAt: null,
    });
    expect(deps.push.sent).toHaveLength(0);
  });

  it('refuses schedule times too soon or too far', async () => {
    const { app } = setup();
    expect((await create(app, { sendAt: '2026-12-09T10:04:00Z' })).body.error).toBe('send_at_too_soon');
    expect((await create(app, { sendAt: '2027-03-01T10:00:00Z' })).body.error).toBe('send_at_too_far');
    expect((await create(app, { sendAt: '2026-12-09T10:05:00Z' })).res.status).toBe(201);
  });

  it('answers 409 for a duplicate id and sends once', async () => {
    const { app, deps } = setup();
    const id = uuid();
    const body = { id, audience: 'all', target: recipeTarget, content };
    expect((await app.request('/api/campaigns', send(body))).status).toBe(201);
    const again = await app.request('/api/campaigns', send(body));
    expect(again.status).toBe(409);
    expect(await again.json()).toEqual({ error: 'duplicate' });
    expect(deps.push.sent).toHaveLength(1);
  });

  it.each([
    ['a missing id', { id: undefined }],
    ['a non-v4 id', { id: 'abc' }],
    ['an empty title', { content: { title: '  ', body: 'x' } }],
    ['a long title', { content: { title: 'x'.repeat(121), body: 'x' } }],
    ['an http image', { content: { ...content, imageUrl: 'http://gokitch.com/x.jpg' } }],
    ['an unknown audience', { audience: 'web' }],
    ['a bad target', { target: { kind: 'recipe', en: { id: 'abc' } } }],
    ['a bad picked item', { picked: { en: { id: '1', title: 'x', imageUrl: 'javascript:alert(1)' } } }],
  ])('rejects %s', async (_, override) => {
    const { app, deps } = setup();
    const res = await app.request(
      '/api/campaigns',
      send({ id: uuid(), audience: 'all', target: recipeTarget, content, ...override }),
    );
    expect(res.status).toBe(400);
    expect(await res.json()).toEqual({ error: 'invalid_request' });
    expect(deps.campaigns.docs.size).toBe(0);
  });

  it('refuses a message over the FCM size limit', async () => {
    const { app, deps } = setup();
    // Each field is within its own limit; together they pass 4 KB
    // (Arabic letters are two bytes each).
    const res = await app.request(
      '/api/campaigns',
      send({
        id: uuid(),
        audience: 'all',
        target: {
          kind: 'category',
          taxonomy: 'occasion',
          en: { id: '316', title: 'د'.repeat(160) },
          ar: { id: '434', title: 'د'.repeat(160) },
        },
        content: {
          title: 'ب'.repeat(120),
          body: 'ب'.repeat(1000),
          imageUrl: `https://gokitch.com/${'a'.repeat(970)}.jpg`,
        },
      }),
    );
    expect(res.status).toBe(400);
    expect(await res.json()).toEqual({ error: 'payload_too_large' });
    expect(deps.push.sent).toHaveLength(0);
    expect(deps.campaigns.docs.size).toBe(0);
  });

  it('records a failed send as failed, with a safe code', async () => {
    const { app, deps } = setup();
    deps.push.failWith = Object.assign(new Error('quota exceeded for token abc'), {
      code: 'messaging/quota-exceeded',
    });
    const { res, body } = await create(app);
    expect(res.status).toBe(201);
    expect(body.campaign).toMatchObject({ status: 'failed', error: 'push_failed', messageId: null });
    expect(deps.campaigns.docs.get(body.campaign.id)?.status).toBe('failed');
  });

  it('answers 503 when the push key is not configured', async () => {
    const { app, deps } = setup(fakeDeps({ ...sender, push: fakePush({ ready: false }) }));
    const { res, body } = await create(app);
    expect(res.status).toBe(503);
    expect(body).toEqual({ error: 'push_not_configured' });
    expect(deps.campaigns.docs.size).toBe(0);
  });

  it('records live mode when sends are real', async () => {
    const { app } = setup(fakeDeps({ ...sender, push: fakePush({ mode: 'live' }) }));
    expect((await create(app)).body.campaign.mode).toBe('live');
  });

  it(`limits a member to ${RATE_LIMIT_PER_HOUR} campaigns an hour`, async () => {
    const { app, deps } = setup();
    for (let i = 0; i < RATE_LIMIT_PER_HOUR; i++) {
      expect((await create(app, { sendAt: '2026-12-10T10:00:00Z' })).res.status).toBe(201);
    }
    const limited = await create(app);
    expect(limited.res.status).toBe(429);
    expect(limited.body).toEqual({ error: 'rate_limited' });

    deps.clock.advance(60 * 60 * 1000 + 1);
    expect((await create(app)).res.status).toBe(201);
  });
});

describe('POST /api/campaigns/test', () => {
  it('sends to the kitch-testing topic without recording it', async () => {
    const { app, deps } = setup();
    const res = await app.request('/api/campaigns/test', send({ target: recipeTarget, content }));
    expect(res.status).toBe(200);
    expect(await res.json()).toEqual({
      messageId: 'projects/kitch-app-30fd7/messages/1',
      mode: 'dry_run',
      sentTo: 'kitch-testing',
    });
    expect(deps.push.sent[0]).toMatchObject({ topic: 'kitch-testing', data: { type: 'recipe' } });
    expect(deps.push.sent[0]?.data).not.toHaveProperty('campaignId');
    expect(deps.push.sent[0]?.fcmOptions).toEqual({ analyticsLabel: 'kitch-notify-test' });
    expect(deps.campaigns.docs.size).toBe(0);
  });

  it('sends to one device token', async () => {
    const { app, deps } = setup();
    const token = 'dEvIcE-ToKeN_1234567890:abc';
    const res = await app.request('/api/campaigns/test', send({ target: { kind: 'home' }, content, token }));
    expect(await res.json()).toMatchObject({ sentTo: 'device' });
    expect(deps.push.sent[0]).toMatchObject({ token });
  });

  it('rejects a malformed token', async () => {
    const { app } = setup();
    const res = await app.request(
      '/api/campaigns/test',
      send({ target: { kind: 'home' }, content, token: 'short' }),
    );
    expect(res.status).toBe(400);
  });

  it.each([
    ['messaging/registration-token-not-registered', 'token_not_registered'],
    ['messaging/invalid-argument', 'push_failed'],
  ])('maps %s to %s', async (code, expected) => {
    const { app, deps } = setup();
    deps.push.failWith = Object.assign(new Error('details'), { code });
    const res = await app.request('/api/campaigns/test', send({ target: { kind: 'home' }, content }));
    expect(res.status).toBe(502);
    expect(await res.json()).toEqual({ error: expected });
  });

  it('answers 503 when the push key is not configured', async () => {
    const { app } = setup(fakeDeps({ ...sender, push: fakePush({ ready: false }) }));
    const res = await app.request('/api/campaigns/test', send({ target: { kind: 'home' }, content }));
    expect(res.status).toBe(503);
    expect(await res.json()).toEqual({ error: 'push_not_configured' });
  });
});

describe('GET /api/campaigns', () => {
  async function seed(deps: FakeDeps, app: ReturnType<typeof createApp>, count: number) {
    const ids: string[] = [];
    for (let i = 0; i < count; i++) {
      ids.push((await create(app)).body.campaign.id);
      deps.clock.advance(60 * 1000);
    }
    return ids;
  }

  it('pages history newest first', async () => {
    const { app, deps } = setup();
    const ids = await seed(deps, app, 5);

    const first = await app.request('/api/campaigns?view=history&limit=2', authed);
    const page1 = (await first.json()) as { items: CampaignRecord[]; nextCursor: string };
    expect(page1.items.map((c) => c.id)).toEqual([ids[4], ids[3]]);
    expect(page1.nextCursor).toBeTypeOf('string');

    const second = await app.request(`/api/campaigns?limit=2&cursor=${page1.nextCursor}`, authed);
    const page2 = (await second.json()) as { items: CampaignRecord[]; nextCursor: string };
    expect(page2.items.map((c) => c.id)).toEqual([ids[2], ids[1]]);

    const third = await app.request(`/api/campaigns?limit=2&cursor=${page2.nextCursor}`, authed);
    const page3 = (await third.json()) as { items: CampaignRecord[]; nextCursor: string | null };
    expect(page3.items.map((c) => c.id)).toEqual([ids[0]]);
    expect(page3.nextCursor).toBeNull();
  });

  it('defaults to 20 a page and rejects bad paging', async () => {
    const { app } = setup();
    expect((await app.request('/api/campaigns?limit=51', authed)).status).toBe(400);
    expect((await app.request('/api/campaigns?cursor=nope', authed)).status).toBe(400);
    expect((await app.request('/api/campaigns?view=drafts', authed)).status).toBe(400);
    const res = await app.request('/api/campaigns', authed);
    expect(await res.json()).toEqual({ items: [], nextCursor: null });
  });

  it('lists scheduled campaigns soonest first', async () => {
    const { app } = setup();
    const later = (await create(app, { sendAt: '2026-12-12T10:00:00Z' })).body.campaign.id;
    const sooner = (await create(app, { sendAt: '2026-12-10T10:00:00Z' })).body.campaign.id;
    await create(app);
    const res = await app.request('/api/campaigns?view=scheduled', authed);
    const body = (await res.json()) as { items: CampaignRecord[]; nextCursor: null };
    expect(body.items.map((c) => c.id)).toEqual([sooner, later]);
    expect(body.nextCursor).toBeNull();
  });

  it('round-trips cursors', () => {
    const cursor = { createdAt: '2026-12-09T10:00:00.000Z', id: uuid() };
    expect(decodeCursor(encodeCursor(cursor))).toEqual(cursor);
    expect(decodeCursor('not-base64-json')).toBeNull();
  });
});

describe('GET /api/campaigns/:id', () => {
  it('returns one campaign, or 404', async () => {
    const { app } = setup();
    const { campaign } = (await create(app)).body;
    const res = await app.request(`/api/campaigns/${campaign.id}`, authed);
    expect(await res.json()).toEqual({ campaign });
    expect((await app.request(`/api/campaigns/${uuid()}`, authed)).status).toBe(404);
    expect((await app.request('/api/campaigns/not-an-id', authed)).status).toBe(404);
  });
});

describe('POST /api/campaigns/:id/cancel', () => {
  it('cancels a scheduled campaign once', async () => {
    const { app, deps } = setup();
    const { campaign } = (await create(app, { sendAt: '2026-12-10T10:00:00Z' })).body;
    const res = await app.request(`/api/campaigns/${campaign.id}/cancel`, { method: 'POST', ...authed });
    expect(res.status).toBe(200);
    expect(((await res.json()) as { campaign: CampaignRecord }).campaign).toMatchObject({
      status: 'cancelled',
      cancelledAt: '2026-12-09T10:00:00.000Z',
      cancelledBy: { email: 'sara@gokitch.com', name: 'Sara Ali' },
    });
    expect(deps.campaigns.docs.get(campaign.id)?.status).toBe('cancelled');

    const again = await app.request(`/api/campaigns/${campaign.id}/cancel`, { method: 'POST', ...authed });
    expect(again.status).toBe(409);
    expect(await again.json()).toEqual({ error: 'not_scheduled' });
  });

  it('refuses sent and unknown campaigns', async () => {
    const { app } = setup();
    const { campaign } = (await create(app)).body;
    expect((await app.request(`/api/campaigns/${campaign.id}/cancel`, { method: 'POST', ...authed })).status).toBe(409);
    expect((await app.request(`/api/campaigns/${uuid()}/cancel`, { method: 'POST', ...authed })).status).toBe(404);
  });
});

describe('GET /api/overview', () => {
  it('counts recent sends and shows what is next', async () => {
    const { app, deps } = setup();
    deps.clock.set('2026-12-01T10:00:00.000Z');
    await create(app); // eight days before "now": not counted
    deps.clock.set('2026-12-09T09:00:00.000Z');
    await create(app);
    deps.push.failWith = new Error('down');
    await create(app); // failed: not counted
    deps.push.failWith = null;
    const next = (await create(app, { sendAt: '2026-12-10T08:00:00Z' })).body.campaign;
    await create(app, { sendAt: '2026-12-11T08:00:00Z' });
    deps.clock.set('2026-12-09T10:00:00.000Z');

    const res = await app.request('/api/overview', authed);
    const body = (await res.json()) as {
      sentLast7Days: number;
      scheduledCount: number;
      nextScheduled: CampaignRecord | null;
      recent: CampaignRecord[];
    };
    expect(body.sentLast7Days).toBe(1);
    expect(body.scheduledCount).toBe(2);
    expect(body.nextScheduled?.id).toBe(next.id);
    expect(body.recent).toHaveLength(5);
  });

  it('is empty at the start', async () => {
    const { app } = setup();
    expect(await (await app.request('/api/overview', authed)).json()).toEqual({
      sentLast7Days: 0,
      scheduledCount: 0,
      nextScheduled: null,
      recent: [],
    });
  });
});
