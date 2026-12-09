import { createHash, timingSafeEqual } from 'node:crypto';

import type { Hono } from 'hono';

import { deliver } from './campaigns.js';
import type { ApiEnv, AppDeps } from './types.js';

export type DispatchResult = { claimed: number; sent: number; failed: number };

/**
 * Sends every scheduled campaign that is due. Each one is claimed by moving
 * it `scheduled -> sending` in a transaction first, so overlapping or
 * repeated ticks never send a campaign twice. Leaves everything scheduled
 * while the push key isn't available.
 */
export async function dispatchDue(deps: AppDeps): Promise<DispatchResult> {
  const result: DispatchResult = { claimed: 0, sent: 0, failed: 0 };
  if (!deps.push.ready()) return result;
  const now = deps.now().toISOString();
  const due = (await deps.campaigns.scheduled())
    .filter((campaign) => campaign.sendAt !== null && campaign.sendAt <= now)
    .sort((a, b) => (a.sendAt ?? '').localeCompare(b.sendAt ?? ''));

  for (const campaign of due) {
    const claimed = await deps.campaigns.transition(campaign.id, 'scheduled', {
      status: 'sending',
    });
    if (claimed === 'not_found' || claimed === 'conflict') continue;
    result.claimed++;
    const outcome = await deliver(deps, claimed);
    if (outcome.status === 'sent') result.sent++;
    else result.failed++;
  }
  return result;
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
