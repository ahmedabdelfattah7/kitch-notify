import { describe, expect, it } from 'vitest';

import { createApp } from '../../api/_lib/app.js';
import { ContentError } from '../../api/_lib/content/types.js';
import { authed, fakeContent, fakeDeps, recipeAr, recipeEn } from './helpers.js';

const member = { members: { 'sara@gokitch.com': { role: 'sender' as const } } };

function appWith(content = fakeContent()) {
  return { app: createApp(fakeDeps({ ...member, content })), content };
}

const post = (body: unknown) => ({
  method: 'POST',
  headers: { ...authed.headers, 'Content-Type': 'application/json' },
  body: JSON.stringify(body),
});

describe('GET /api/content/search', () => {
  it('needs a team member', async () => {
    const { app } = appWith();
    expect((await app.request('/api/content/search?kind=recipe&lang=en&q=x')).status).toBe(401);
    const outsider = createApp(fakeDeps());
    expect((await outsider.request('/api/content/search?kind=recipe&lang=en', authed)).status).toBe(403);
  });

  it('searches the requested kind and language', async () => {
    const { app, content } = appWith();
    const res = await app.request('/api/content/search?kind=recipe&lang=ar&q=دجاج', authed);
    expect(res.status).toBe(200);
    expect(await res.json()).toEqual({ items: [recipeEn] });
    expect(content.calls).toEqual([['search', 'recipe', 'ar', 'دجاج']]);
  });

  it('rejects unknown kinds and languages', async () => {
    const { app } = appWith();
    expect((await app.request('/api/content/search?kind=post&lang=en', authed)).status).toBe(400);
    expect((await app.request('/api/content/search?kind=recipe&lang=fr', authed)).status).toBe(400);
  });

  it('says when chef lookups are not set up', async () => {
    const content = fakeContent();
    content.search = async () => {
      throw new ContentError('kitch_login_missing');
    };
    const res = await appWith(content).app.request('/api/content/search?kind=chef&lang=en', authed);
    expect(res.status).toBe(503);
    expect(await res.json()).toEqual({ error: 'kitch_login_missing' });
  });

  it('answers 502 when gokitch.com fails', async () => {
    const content = fakeContent();
    content.search = async () => {
      throw new ContentError('upstream');
    };
    const res = await appWith(content).app.request('/api/content/search?kind=brand&lang=en', authed);
    expect(res.status).toBe(502);
  });
});

describe('GET /api/content/pair', () => {
  it('returns both language versions', async () => {
    const { app, content } = appWith();
    const res = await app.request('/api/content/pair?kind=recipe&lang=en&id=25601', authed);
    expect(await res.json()).toEqual({ en: recipeEn, ar: recipeAr });
    expect(content.calls).toEqual([['pair', 'recipe', 'en', '25601', null]]);
  });

  it('needs a taxonomy for categories and a numeric id', async () => {
    const { app } = appWith();
    expect((await app.request('/api/content/pair?kind=category&lang=en&id=316', authed)).status).toBe(400);
    expect((await app.request('/api/content/pair?kind=recipe&lang=en&id=../x', authed)).status).toBe(400);
    const ok = await app.request('/api/content/pair?kind=category&lang=en&id=316&taxonomy=occasion', authed);
    expect(ok.status).toBe(200);
  });

  it('answers 404 for missing content', async () => {
    const content = fakeContent();
    content.pair = async () => {
      throw new ContentError('content_not_found');
    };
    const res = await appWith(content).app.request('/api/content/pair?kind=brand&lang=en&id=1139', authed);
    expect(res.status).toBe(404);
    expect(await res.json()).toEqual({ error: 'content_not_found' });
  });
});

describe('POST /api/payload/preview', () => {
  it('returns the data map for a destination', async () => {
    const { app } = appWith();
    const res = await app.request(
      '/api/payload/preview',
      post({ target: { kind: 'recipe', en: { id: '25601' }, ar: { id: '25627' } } }),
    );
    expect(res.status).toBe(200);
    expect(await res.json()).toEqual({
      data: { type: 'recipe', recipeId_en: '25601', recipeId_ar: '25627', recipeId: '25601' },
    });
  });

  it('rejects invalid destinations and bodies', async () => {
    const { app } = appWith();
    expect((await app.request('/api/payload/preview', post({ target: { kind: 'url' } }))).status).toBe(400);
    expect((await app.request('/api/payload/preview', { ...post({}), body: 'not json' })).status).toBe(400);
  });

  it('needs a team member', async () => {
    const { app } = appWith();
    const res = await app.request('/api/payload/preview', {
      method: 'POST',
      body: JSON.stringify({ target: { kind: 'home' } }),
    });
    expect(res.status).toBe(401);
  });
});
