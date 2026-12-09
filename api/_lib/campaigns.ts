import type { Context, Hono } from 'hono';
import { bodyLimit } from 'hono/body-limit';
import type { Message } from 'firebase-admin/messaging';
import { z } from 'zod';

import { requireMember } from './auth.js';
import {
  buildFcmMessage,
  campaignAnalyticsLabel,
  KITCH_AUDIENCES,
  TEST_ANALYTICS_LABEL,
  type FcmTarget,
} from './notification/fcm-message.js';
import { buildNotificationData, TapTargetSchema } from './notification/tap-target.js';
import { pushErrorCode } from './push.js';
import {
  AudienceSchema,
  ClientId,
  jsonBody,
  MAX_BODY_BYTES,
  PickedSchema,
  PushContentSchema,
} from './schemas.js';
import type {
  ApiEnv,
  AppDeps,
  Audience,
  CampaignContent,
  CampaignRecord,
  HistoryCursor,
  Person,
} from './types.js';

/** Campaigns one member may create per rolling hour. */
export const RATE_LIMIT_PER_HOUR = 20;
const MIN_SCHEDULE_MS = 5 * 60 * 1000;
const MAX_SCHEDULE_MS = 60 * 24 * 60 * 60 * 1000;
/** FCM's limit for a message's notification and data. */
const MAX_PAYLOAD_BYTES = 4096;
const HOUR_MS = 60 * 60 * 1000;
const WEEK_MS = 7 * 24 * HOUR_MS;

const CreateBody = z.object({
  id: ClientId,
  audience: AudienceSchema,
  target: TapTargetSchema,
  picked: PickedSchema,
  content: PushContentSchema,
  sendAt: z.iso.datetime({ offset: true }).nullish(),
});

const TestBody = z.object({
  target: TapTargetSchema,
  content: PushContentSchema,
  token: z
    .string()
    .regex(/^[A-Za-z0-9_:-]{20,4096}$/)
    .nullish(),
});

const ListQuery = z.object({
  view: z.enum(['history', 'scheduled']).default('history'),
  cursor: z.string().max(200).optional(),
  limit: z.coerce.number().int().min(1).max(50).default(20),
});

/** Who receives a campaign, in the Kitch production project. */
export function audienceTarget(audience: Audience): FcmTarget {
  switch (audience) {
    case 'all':
      return KITCH_AUDIENCES.production;
    case 'android':
      return { topic: 'all_android_users' };
    case 'ios':
      return { topic: 'all_ios_users' };
  }
}

/** The FCM message for a stored campaign (its data already has campaignId). */
export function campaignMessage(campaign: CampaignRecord): Message {
  return buildFcmMessage({
    target: audienceTarget(campaign.audience),
    content: pushContent(campaign.content),
    data: campaign.data,
    analyticsLabel: campaignAnalyticsLabel(campaign.id),
  });
}

function pushContent(content: CampaignContent) {
  return content.imageUrl
    ? { title: content.title, body: content.body, imageUrl: content.imageUrl }
    : { title: content.title, body: content.body };
}

/** Whether the parts FCM limits to 4 KB fit. */
export function fitsFcmLimit(message: Message): boolean {
  const size = Buffer.byteLength(
    JSON.stringify({ notification: message.notification, data: message.data }),
    'utf8',
  );
  return size <= MAX_PAYLOAD_BYTES;
}

/**
 * Sends a campaign that is already marked `sending`, then records the
 * outcome. Never throws: a failed send makes the campaign `failed`, and the
 * caller gets the real outcome even if recording it fails.
 */
export async function deliver(deps: AppDeps, campaign: CampaignRecord): Promise<CampaignRecord> {
  let patch: Partial<CampaignRecord>;
  try {
    const messageId = await deps.push.send(campaignMessage(campaign));
    patch = { status: 'sent', messageId, sentAt: deps.now().toISOString(), error: null };
  } catch (err) {
    patch = { status: 'failed', error: pushErrorCode(err) };
  }
  await recordOutcome(deps, campaign.id, patch);
  return { ...campaign, ...patch };
}

/**
 * Stores a send's outcome, trying twice. If both tries fail the campaign
 * stays `sending` until the cron marks it `interrupted`; a push that went out
 * is still reported as sent.
 */
async function recordOutcome(
  deps: AppDeps,
  id: string,
  patch: Partial<CampaignRecord>,
): Promise<void> {
  for (let attempt = 1; attempt <= 2; attempt++) {
    try {
      await deps.campaigns.update(id, patch);
      return;
    } catch (err) {
      if (attempt === 2) console.error('[campaigns] outcome not recorded:', id, errorName(err));
    }
  }
}

/** An error's class name only: messages can carry stored data. */
export const errorName = (err: unknown): string => (err instanceof Error ? err.name : 'unknown');

export function encodeCursor(cursor: HistoryCursor): string {
  return Buffer.from(JSON.stringify([cursor.createdAt, cursor.id]), 'utf8').toString('base64url');
}

export function decodeCursor(raw: string): HistoryCursor | null {
  try {
    const parsed: unknown = JSON.parse(Buffer.from(raw, 'base64url').toString('utf8'));
    const [createdAt, id] = z.tuple([z.iso.datetime(), ClientId]).parse(parsed);
    return { createdAt, id };
  } catch {
    return null;
  }
}

const person = (c: Context<ApiEnv>): Person => ({
  email: c.var.member.email,
  name: c.var.member.name,
});

const tooLarge = bodyLimit({
  maxSize: MAX_BODY_BYTES,
  onError: (c) => c.json({ error: 'too_large' }, 413),
});

/** `/api/campaigns*` and `/api/overview` (docs/API.md). */
export function registerCampaignRoutes(app: Hono<ApiEnv>, deps: AppDeps) {
  app.use('/campaigns', requireMember(deps));
  app.use('/campaigns/*', requireMember(deps));
  app.use('/overview', requireMember(deps));

  app.post('/campaigns', tooLarge, async (c) => {
    const body = CreateBody.safeParse(await jsonBody(c.req));
    if (!body.success) return c.json({ error: 'invalid_request' }, 400);
    const { id, audience, target, picked, content, sendAt } = body.data;
    const now = deps.now();

    let sendAtIso: string | null = null;
    if (sendAt) {
      const at = Date.parse(sendAt);
      if (at < now.getTime() + MIN_SCHEDULE_MS) return c.json({ error: 'send_at_too_soon' }, 400);
      if (at > now.getTime() + MAX_SCHEDULE_MS) return c.json({ error: 'send_at_too_far' }, 400);
      sendAtIso = new Date(at).toISOString();
    }

    if (!deps.push.ready()) return c.json({ error: 'push_not_configured' }, 503);

    const campaign: CampaignRecord = {
      id,
      status: sendAtIso ? 'scheduled' : 'sending',
      mode: deps.push.mode,
      audience,
      target,
      picked,
      content,
      data: { ...buildNotificationData(target), campaignId: id },
      sendAt: sendAtIso,
      createdAt: now.toISOString(),
      createdBy: person(c),
      sentAt: null,
      messageId: null,
      error: null,
      cancelledAt: null,
      cancelledBy: null,
    };
    if (!fitsFcmLimit(campaignMessage(campaign))) {
      return c.json({ error: 'payload_too_large' }, 400);
    }

    const since = new Date(now.getTime() - HOUR_MS).toISOString();
    const recent = await deps.campaigns.createdSince(since);
    const mine = recent.filter((r) => r.createdBy.email === campaign.createdBy.email);
    if (mine.length >= RATE_LIMIT_PER_HOUR) return c.json({ error: 'rate_limited' }, 429);

    if (!(await deps.campaigns.create(campaign))) return c.json({ error: 'duplicate' }, 409);
    const result = sendAtIso ? campaign : await deliver(deps, campaign);
    return c.json({ campaign: result }, 201);
  });

  app.post('/campaigns/test', tooLarge, async (c) => {
    const body = TestBody.safeParse(await jsonBody(c.req));
    if (!body.success) return c.json({ error: 'invalid_request' }, 400);
    const { target, content, token } = body.data;
    if (!deps.push.ready()) return c.json({ error: 'push_not_configured' }, 503);

    const message = buildFcmMessage({
      target: token ? { token } : KITCH_AUDIENCES.testing,
      content: pushContent(content),
      data: buildNotificationData(target),
      analyticsLabel: TEST_ANALYTICS_LABEL,
    });
    if (!fitsFcmLimit(message)) return c.json({ error: 'payload_too_large' }, 400);

    try {
      const messageId = await deps.push.send(message);
      return c.json({
        messageId,
        mode: deps.push.mode,
        sentTo: token ? 'device' : 'kitch-testing',
      });
    } catch (err) {
      const code = pushErrorCode(err);
      if (code === 'push_not_configured') return c.json({ error: code }, 503);
      return c.json({ error: code }, 502);
    }
  });

  app.get('/campaigns', async (c) => {
    const query = ListQuery.safeParse(c.req.query());
    if (!query.success) return c.json({ error: 'invalid_request' }, 400);
    const { view, cursor: rawCursor, limit } = query.data;

    if (view === 'scheduled') {
      const items = (await deps.campaigns.scheduled()).sort(bySendAt);
      return c.json({ items, nextCursor: null });
    }

    const cursor = rawCursor ? decodeCursor(rawCursor) : null;
    if (rawCursor && !cursor) return c.json({ error: 'invalid_request' }, 400);
    const page = await deps.campaigns.page(limit + 1, cursor);
    const items = page.slice(0, limit);
    const last = items.at(-1);
    const nextCursor =
      page.length > limit && last ? encodeCursor({ createdAt: last.createdAt, id: last.id }) : null;
    return c.json({ items, nextCursor });
  });

  app.get('/campaigns/:id', async (c) => {
    const id = ClientId.safeParse(c.req.param('id'));
    const campaign = id.success ? await deps.campaigns.get(id.data) : null;
    if (!campaign) return c.json({ error: 'not_found' }, 404);
    return c.json({ campaign });
  });

  app.post('/campaigns/:id/cancel', async (c) => {
    const id = ClientId.safeParse(c.req.param('id'));
    if (!id.success) return c.json({ error: 'not_found' }, 404);
    const result = await deps.campaigns.transition(id.data, 'scheduled', {
      status: 'cancelled',
      cancelledAt: deps.now().toISOString(),
      cancelledBy: person(c),
    });
    if (result === 'not_found') return c.json({ error: 'not_found' }, 404);
    if (result === 'conflict') return c.json({ error: 'not_scheduled' }, 409);
    return c.json({ campaign: result });
  });

  app.get('/overview', async (c) => {
    const now = deps.now().getTime();
    const [sent, scheduled, recent] = await Promise.all([
      deps.campaigns.sentSince(new Date(now - WEEK_MS).toISOString()),
      deps.campaigns.scheduled(),
      deps.campaigns.page(5, null),
    ]);
    const upcoming = scheduled.sort(bySendAt);
    return c.json({
      sentLast7Days: sent.filter((campaign) => campaign.status === 'sent').length,
      scheduledCount: upcoming.length,
      nextScheduled: upcoming[0] ?? null,
      recent,
    });
  });
}

function bySendAt(a: CampaignRecord, b: CampaignRecord): number {
  return (a.sendAt ?? '').localeCompare(b.sendAt ?? '') || a.id.localeCompare(b.id);
}

