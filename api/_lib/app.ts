import { Hono } from 'hono';
import { bodyLimit } from 'hono/body-limit';
import { z } from 'zod';

import { requireMember } from './auth.js';
import { registerCampaignRoutes } from './campaigns.js';
import {
  CATEGORY_TAXONOMIES,
  CONTENT_KINDS,
  ContentError,
  type ContentErrorCode,
  LANGS,
} from './content/types.js';
import { registerCronRoutes } from './cron.js';
import { ConfigError } from './env.js';
import { registerMemberRoutes } from './members.js';
import { buildNotificationData, TapTargetSchema } from './notification/tap-target.js';
import { registerTemplateRoutes } from './templates.js';
import type { ApiEnv, AppDeps } from './types.js';

const SearchQuery = z.object({
  kind: z.enum(CONTENT_KINDS),
  lang: z.enum(LANGS),
  q: z.string().max(80).default(''),
});

const PairQuery = z
  .object({
    kind: z.enum(CONTENT_KINDS),
    lang: z.enum(LANGS),
    id: z.string().regex(/^\d{1,12}$/),
    taxonomy: z.enum(CATEGORY_TAXONOMIES).optional(),
  })
  .refine((q) => q.kind !== 'category' || q.taxonomy !== undefined, {
    path: ['taxonomy'],
    message: 'required for a category',
  });

const PreviewBody = z.object({ target: TapTargetSchema });

const CONTENT_ERROR_STATUS: Record<ContentErrorCode, 404 | 502 | 503> = {
  content_not_found: 404,
  upstream: 502,
  kitch_login_missing: 503,
  kitch_login_rejected: 503,
};

/**
 * The dashboard API. Pure: everything external comes in through [deps], so
 * tests build it with fakes and `api/index.ts` with Firebase and gokitch.com.
 */
export function createApp(deps: AppDeps) {
  const app = new Hono<ApiEnv>().basePath('/api');

  app.use('*', async (c, next) => {
    await next();
    c.header('Cache-Control', 'no-store');
    c.header('X-Content-Type-Options', 'nosniff');
  });

  app.get('/health', (c) => c.json({ ok: true }));

  app.use('/me', requireMember(deps));
  app.get('/me', (c) => {
    const { email, name, photoUrl, role } = c.var.member;
    return c.json({
      email,
      name,
      photoUrl,
      role,
      push: { mode: deps.push.mode, ready: deps.push.ready() },
    });
  });

  // Content lookups for the "When tapped, open" picker.
  app.use('/content/*', requireMember(deps));

  app.get('/content/search', async (c) => {
    const query = SearchQuery.safeParse(c.req.query());
    if (!query.success) return c.json({ error: 'invalid_request' }, 400);
    const { kind, lang, q } = query.data;
    return c.json({ items: await deps.content.search(kind, lang, q) });
  });

  app.get('/content/pair', async (c) => {
    const query = PairQuery.safeParse(c.req.query());
    if (!query.success) return c.json({ error: 'invalid_request' }, 400);
    const { kind, lang, id, taxonomy } = query.data;
    return c.json(await deps.content.pair(kind, lang, id, taxonomy ?? null));
  });

  // The FCM data map a tap destination becomes (shown to the sender, and
  // reused by the send endpoint).
  app.use('/payload/*', requireMember(deps));
  app.post(
    '/payload/preview',
    bodyLimit({ maxSize: 16 * 1024, onError: (c) => c.json({ error: 'too_large' }, 413) }),
    async (c) => {
      const body = PreviewBody.safeParse(await c.req.json().catch(() => null));
      if (!body.success) return c.json({ error: 'invalid_request' }, 400);
      return c.json({ data: buildNotificationData(body.data.target) });
    },
  );

  registerCampaignRoutes(app, deps);
  registerTemplateRoutes(app, deps);
  registerMemberRoutes(app, deps);
  registerCronRoutes(app, deps);

  app.notFound((c) => c.json({ error: 'not_found' }, 404));

  app.onError((err, c) => {
    if (err instanceof ContentError) {
      if (err.code !== 'content_not_found') console.warn('[content] lookup failed:', err.code);
      return c.json({ error: err.code }, CONTENT_ERROR_STATUS[err.code]);
    }
    // Only config errors have messages known to be free of user data.
    console.error(
      '[api] unhandled error:',
      err instanceof ConfigError ? err.message : err.name,
    );
    return c.json({ error: 'internal' }, 500);
  });

  return app;
}
