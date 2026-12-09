import { describe, expect, it, vi } from 'vitest';

import { createApp } from '../../api/_lib/app.js';
import { dispatchDue } from '../../api/_lib/cron.js';
import type { CampaignRecord } from '../../api/_lib/types.js';
import { fakeDeps, fakePush, type FakeDeps } from './helpers.js';

function scheduled(id: string, sendAt: string): CampaignRecord {
  return {
    id,
    status: 'scheduled',
    mode: 'dry_run',
    audience: 'android',
    target: { kind: 'home' },
    picked: { en: null, ar: null },
    content: { title: 'Hi', body: 'There', imageUrl: null },
    data: { campaignId: id },
    sendAt,
    createdAt: '2026-12-09T09:00:00.000Z',
    createdBy: { email: 'sara@gokitch.com', name: 'Sara' },
    sentAt: null,
    messageId: null,
    error: null,
    cancelledAt: null,
    cancelledBy: null,
  };
}

const ID_A = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const ID_B = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';

async function seed(deps: FakeDeps) {
  await deps.campaigns.create(scheduled(ID_A, '2026-12-09T09:59:00.000Z'));
  await deps.campaigns.create(scheduled(ID_B, '2026-12-09T10:30:00.000Z'));
}

const tick = (secret = 'cron-secret') => ({ headers: { Authorization: `Bearer ${secret}` } });

describe('/api/cron/dispatch', () => {
  it('sends due campaigns once, however many ticks run', async () => {
    const deps = fakeDeps();
    await seed(deps);
    const app = createApp(deps);

    const [first, second] = await Promise.all([
      app.request('/api/cron/dispatch', tick()),
      app.request('/api/cron/dispatch', { method: 'POST', ...tick() }),
    ]);
    const results = [await first.json(), await second.json()];
    expect(results).toContainEqual({ claimed: 1, sent: 1, failed: 0, interrupted: 0 });
    expect(deps.push.sent).toHaveLength(1);
    expect(deps.push.sent[0]).toMatchObject({ topic: 'all_android_users', data: { campaignId: ID_A } });
    expect(deps.campaigns.docs.get(ID_A)).toMatchObject({ status: 'sent', sentAt: '2026-12-09T10:00:00.000Z' });
    expect(deps.campaigns.docs.get(ID_B)?.status).toBe('scheduled');

    expect(await (await app.request('/api/cron/dispatch', tick())).json()).toEqual({
      claimed: 0,
      sent: 0,
      failed: 0,
      interrupted: 0,
    });
    deps.clock.set('2026-12-09T10:31:00.000Z');
    expect(await (await app.request('/api/cron/dispatch', tick())).json()).toEqual({
      claimed: 1,
      sent: 1,
      failed: 0,
      interrupted: 0,
    });
    expect(deps.push.sent).toHaveLength(2);
  });

  it('marks a failed send as failed', async () => {
    const deps = fakeDeps();
    await seed(deps);
    deps.push.failWith = new Error('boom');
    expect(await dispatchDue(deps)).toEqual({ claimed: 1, sent: 0, failed: 1, interrupted: 0 });
    expect(deps.campaigns.docs.get(ID_A)).toMatchObject({ status: 'failed', error: 'push_failed' });
  });

  it('marks campaigns stuck in sending as interrupted, and never resends them', async () => {
    const deps = fakeDeps();
    // Claimed for 09:40 by a tick that stopped before recording the outcome.
    await deps.campaigns.create({ ...scheduled(ID_A, '2026-12-09T09:40:00.000Z'), status: 'sending' });
    // Claimed for 09:55: a tick may still be sending it.
    await deps.campaigns.create({ ...scheduled(ID_B, '2026-12-09T09:55:00.000Z'), status: 'sending' });
    expect(await dispatchDue(deps)).toEqual({ claimed: 0, sent: 0, failed: 0, interrupted: 1 });
    expect(deps.campaigns.docs.get(ID_A)).toMatchObject({ status: 'failed', error: 'interrupted' });
    expect(deps.campaigns.docs.get(ID_B)?.status).toBe('sending');
    expect(deps.push.sent).toHaveLength(0);
  });

  it('keeps dispatching when one campaign hits a storage error', async () => {
    const deps = fakeDeps();
    await deps.campaigns.create(scheduled(ID_A, '2026-12-09T09:58:00.000Z'));
    await deps.campaigns.create(scheduled(ID_B, '2026-12-09T09:59:00.000Z'));
    const transition = deps.campaigns.transition;
    deps.campaigns.transition = async (id, from, patch) => {
      if (id === ID_A) throw new Error('unavailable: holds stored data');
      return transition(id, from, patch);
    };
    const warn = vi.spyOn(console, 'warn').mockImplementation(() => {});
    try {
      expect(await dispatchDue(deps)).toEqual({ claimed: 1, sent: 1, failed: 0, interrupted: 0 });
      expect(warn).toHaveBeenCalledWith('[cron] dispatch failed:', ID_A, 'Error');
    } finally {
      warn.mockRestore();
    }
    expect(deps.campaigns.docs.get(ID_A)?.status).toBe('scheduled');
    expect(deps.campaigns.docs.get(ID_B)?.status).toBe('sent');
  });

  it('skips cancelled campaigns', async () => {
    const deps = fakeDeps();
    await seed(deps);
    await deps.campaigns.update(ID_A, { status: 'cancelled' });
    expect(await dispatchDue(deps)).toEqual({ claimed: 0, sent: 0, failed: 0, interrupted: 0 });
  });

  it('needs the secret', async () => {
    const deps = fakeDeps();
    await seed(deps);
    const app = createApp(deps);
    expect((await app.request('/api/cron/dispatch')).status).toBe(401);
    const wrong = await app.request('/api/cron/dispatch', tick('nope'));
    expect(wrong.status).toBe(401);
    expect(await wrong.json()).toEqual({ error: 'unauthorized' });
    expect(deps.push.sent).toHaveLength(0);
  });

  it('is unavailable without a configured secret', async () => {
    const res = await createApp(fakeDeps({ cronSecret: null })).request('/api/cron/dispatch', tick());
    expect(res.status).toBe(503);
    expect(await res.json()).toEqual({ error: 'cron_not_configured' });
  });

  it('leaves campaigns scheduled while the push key is missing', async () => {
    const deps = fakeDeps({ push: fakePush({ ready: false }) });
    await seed(deps);
    const res = await createApp(deps).request('/api/cron/dispatch', tick());
    expect(res.status).toBe(503);
    expect(await res.json()).toEqual({ error: 'push_not_configured' });
    expect(deps.campaigns.docs.get(ID_A)?.status).toBe('scheduled');
  });
});
