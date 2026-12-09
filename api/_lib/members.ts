import type { Hono } from 'hono';
import { bodyLimit } from 'hono/body-limit';
import { createMiddleware } from 'hono/factory';
import { z } from 'zod';

import { requireMember } from './auth.js';
import { jsonBody, MAX_BODY_BYTES } from './schemas.js';
import type { ApiEnv, AppDeps, Person, TeamRecord } from './types.js';

/** The API's `TeamMember` shape (docs/API.md). */
type TeamMember = {
  email: string;
  name: string | null;
  role: 'admin' | 'sender';
  bootstrap: boolean;
  addedAt: string | null;
  addedBy: Person | null;
};

/** The `:email` path parameter, which Hono has already URL-decoded. */
const EmailParam = z
  .string()
  .transform((raw) => raw.trim().toLowerCase())
  .pipe(z.email().max(254));

const PutBody = z.object({
  role: z.enum(['admin', 'sender']),
  name: z
    .string()
    .trim()
    .max(120)
    .nullish()
    .transform((value) => (value ? value : null)),
});

const requireAdmin = createMiddleware<ApiEnv>(async (c, next) => {
  if (c.var.member.role !== 'admin') return c.json({ error: 'forbidden' }, 403);
  await next();
});

function toMember(record: TeamRecord | undefined, email: string, bootstrap: boolean): TeamMember {
  return {
    email,
    name: record?.name?.trim() || null,
    role: bootstrap ? 'admin' : (record?.role ?? 'sender'),
    bootstrap,
    addedAt: record?.addedAt ?? null,
    addedBy: record?.addedBy ?? null,
  };
}

/** `/api/members*` (docs/API.md): the allowlist, admins only. */
export function registerMemberRoutes(app: Hono<ApiEnv>, deps: AppDeps) {
  app.use('/members', requireMember(deps), requireAdmin);
  app.use('/members/*', requireMember(deps), requireAdmin);

  app.get('/members', async (c) => {
    const records = (await deps.team.list()).filter((record) => !record.disabled);
    const byEmail = new Map(records.map((record) => [record.email, record]));
    const emails = new Set([...byEmail.keys(), ...deps.bootstrapAdminEmails()]);
    const items = [...emails]
      .sort()
      .map((email) => toMember(byEmail.get(email), email, deps.isBootstrapAdmin(email)));
    return c.json({ items });
  });

  app.put(
    '/members/:email',
    bodyLimit({ maxSize: MAX_BODY_BYTES, onError: (c) => c.json({ error: 'too_large' }, 413) }),
    async (c) => {
      const email = EmailParam.safeParse(c.req.param('email'));
      const body = PutBody.safeParse(await jsonBody(c.req));
      if (!email.success || !body.success) return c.json({ error: 'invalid_request' }, 400);
      if (deps.isBootstrapAdmin(email.data)) return c.json({ error: 'bootstrap_admin' }, 409);
      // Like removing yourself: a slip would lock you out of this page.
      if (email.data === c.var.member.email) return c.json({ error: 'cannot_change_self' }, 409);

      const existing = (await deps.team.list()).find((record) => record.email === email.data);
      const keepAdded = existing && !existing.disabled;
      const record: TeamRecord = {
        email: email.data,
        role: body.data.role,
        ...(body.data.name ? { name: body.data.name } : {}),
        addedAt: keepAdded ? (existing.addedAt ?? deps.now().toISOString()) : deps.now().toISOString(),
        addedBy: keepAdded && existing.addedBy
          ? existing.addedBy
          : { email: c.var.member.email, name: c.var.member.name },
      };
      await deps.team.put(record);
      return c.json({ member: toMember(record, email.data, false) });
    },
  );

  app.delete('/members/:email', async (c) => {
    const email = EmailParam.safeParse(c.req.param('email'));
    if (!email.success) return c.json({ error: 'invalid_request' }, 400);
    if (email.data === c.var.member.email) return c.json({ error: 'cannot_remove_self' }, 409);
    if (deps.isBootstrapAdmin(email.data)) return c.json({ error: 'bootstrap_admin' }, 409);
    await deps.team.delete(email.data);
    return c.json({ ok: true });
  });
}
