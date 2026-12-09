import { createHash, timingSafeEqual } from 'node:crypto';

import type { Hono } from 'hono';

import { deliver, errorName } from './campaigns.js';
import type { ApiEnv, AppDeps } from './types.js';

export type DispatchResult = { claimed: number; sent: number; failed: number; interrupted: number };

/**
 * How long a campaign may stay `sending` past its send time (or creation, for
 * send-now) before it counts as cut off mid-send.
 */
export const STALE_SENDING_MS = 10 * 60 * 1000;

/**
 * Sends every scheduled campaign that is due. Each one is claimed by moving
 * it `scheduled -> sending` in a transaction first, so overlapping or
 * repeated ticks never send a campaign twice. Leaves everything scheduled
 * while the push key isn't available. One campaign's storage error doesn't
 * hold up the others.
 */
export async function dispatchDue(deps: AppDeps): Promise<DispatchResult> {
  const result: DispatchResult = { claimed: 0, sent: 0, failed: 0, interrupted: 0 };
  if (!deps.push.ready()) return result;
  const nowMs = deps.now().getTime();
  result.interrupted = await failStaleSends(deps, nowMs);

  const now = new Date(nowMs).toISOString();
  const due = (await deps.campaigns.scheduled())
    .filter((campaign) => campaign.sendAt !== null && campaign.sendAt <= now)
    .sort((a, b) => (a.sendAt ?? '').localeCompare(b.sendAt ?? ''));

  for (const campaign of due) {
    try {
      const claimed = await deps.campaigns.transition(campaign.id, 'scheduled', {
        status: 'sending',
      });
      if (claimed === 'not_found' || claimed === 'conflict') continue;
      result.claimed++;
      const outcome = await deliver(deps, claimed);
      if (outcome.status === 'sent') result.sent++;
      else result.failed++;
    } catch (err) {
      console.warn('[cron] dispatch failed:', campaign.id, errorName(err));
    }
  }
  return result;
}

/**
 * Marks campaigns stuck in `sending` for over [STALE_SENDING_MS] as failed
 * with `interrupted`: whatever was sending them stopped before recording the
 * outcome, so whether the push went out is unknown. They are never resent. A
 * send that is in fact still running records its real outcome over this.
 */
async function failStaleSends(deps: AppDeps, nowMs: number): Promise<number> {
  let count = 0;
  try {
    for (const campaign of await deps.campaigns.sending()) {
      const since = Date.parse(campaign.sendAt ?? campaign.createdAt);
      if (!(nowMs - since > STALE_SENDING_MS)) continue;
      const changed = await deps.campaigns.transition(campaign.id, 'sending', {
        status: 'failed',
        error: 'interrupted',
      });
      if (changed !== 'not_found' && changed !== 'conflict') count++;
    }
  } catch (err) {
    console.warn('[cron] stale sweep failed:', errorName(err));
  }
  return count;
}

const digest = (value: string) => createHash('sha256').update(value, 'utf8').digest();

function secretMatches(header: string | undefined, secret: string): boolean {
  const match = /^Bearer\s+(\S+)$/i.exec(header ?? '');
  if (!match?.[1]) return false;
  return timingSafeEqual(digest(match[1]), digest(secret));
}

/** `/api/cron/dispatch`, called every minute by an external timer. */
export function registerCronRoutes(app: Hono<ApiEnv>, deps: AppDeps) {
  app.on(['GET', 'POST'], '/cron/dispatch', async (c) => {
    if (!deps.cronSecret) return c.json({ error: 'cron_not_configured' }, 503);
    if (!secretMatches(c.req.header('Authorization'), deps.cronSecret)) {
      return c.json({ error: 'unauthorized' }, 401);
    }
    if (!deps.push.ready()) return c.json({ error: 'push_not_configured' }, 503);
    const result = await dispatchDue(deps);
    if (result.claimed > 0) console.info('[cron] dispatched', result);
    return c.json(result);
  });
}
