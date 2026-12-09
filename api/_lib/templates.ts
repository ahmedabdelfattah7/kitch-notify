import type { Context, Hono } from 'hono';
import { bodyLimit } from 'hono/body-limit';
import { z } from 'zod';

import { requireMember } from './auth.js';
import { TapTargetSchema } from './notification/tap-target.js';
import {
  AudienceSchema,
  ClientId,
  DraftContentSchema,
  jsonBody,
  MAX_BODY_BYTES,
  PickedSchema,
} from './schemas.js';
import type { ApiEnv, AppDeps, Person, TemplateRecord } from './types.js';

const Fields = {
  name: z.string().trim().min(1).max(80),
  audience: AudienceSchema,
  target: TapTargetSchema,
  picked: PickedSchema,
  content: DraftContentSchema,
};
const CreateBody = z.object({ id: ClientId, ...Fields });
const UpdateBody = z.object(Fields);

const person = (c: Context<ApiEnv>): Person => ({
  email: c.var.member.email,
  name: c.var.member.name,
});

const tooLarge = bodyLimit({
  maxSize: MAX_BODY_BYTES,
  onError: (c) => c.json({ error: 'too_large' }, 413),
});

/** `/api/templates*` (docs/API.md): reusable drafts any member can manage. */
export function registerTemplateRoutes(app: Hono<ApiEnv>, deps: AppDeps) {
  app.use('/templates', requireMember(deps));
  app.use('/templates/*', requireMember(deps));

  app.get('/templates', async (c) => {
    const items = (await deps.templates.list()).sort(
      (a, b) => b.updatedAt.localeCompare(a.updatedAt) || a.id.localeCompare(b.id),
    );
    return c.json({ items });
  });

  app.get('/templates/:id', async (c) => {
    const id = ClientId.safeParse(c.req.param('id'));
    const template = id.success ? await deps.templates.get(id.data) : null;
    if (!template) return c.json({ error: 'not_found' }, 404);
    return c.json({ template });
  });

  app.post('/templates', tooLarge, async (c) => {
    const body = CreateBody.safeParse(await jsonBody(c.req));
    if (!body.success) return c.json({ error: 'invalid_request' }, 400);
    const now = deps.now().toISOString();
    const template: TemplateRecord = {
      ...body.data,
      createdAt: now,
      updatedAt: now,
      updatedBy: person(c),
    };
    if (!(await deps.templates.create(template))) return c.json({ error: 'duplicate' }, 409);
    return c.json({ template }, 201);
  });

  app.put('/templates/:id', tooLarge, async (c) => {
    const id = ClientId.safeParse(c.req.param('id'));
    if (!id.success) return c.json({ error: 'not_found' }, 404);
    const body = UpdateBody.safeParse(await jsonBody(c.req));
    if (!body.success) return c.json({ error: 'invalid_request' }, 400);
    const existing = await deps.templates.get(id.data);
    if (!existing) return c.json({ error: 'not_found' }, 404);
    const template: TemplateRecord = {
      ...body.data,
      id: id.data,
      createdAt: existing.createdAt,
      updatedAt: deps.now().toISOString(),
      updatedBy: person(c),
    };
    if (!(await deps.templates.replace(template))) return c.json({ error: 'not_found' }, 404);
    return c.json({ template });
  });

  app.delete('/templates/:id', async (c) => {
    const id = ClientId.safeParse(c.req.param('id'));
    if (!id.success || !(await deps.templates.delete(id.data))) {
      return c.json({ error: 'not_found' }, 404);
    }
    return c.json({ ok: true });
  });
}
