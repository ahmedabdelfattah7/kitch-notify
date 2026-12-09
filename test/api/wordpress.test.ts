import { describe, expect, it } from 'vitest';

import { ContentError } from '../../api/_lib/content/types.js';
import {
  createWordPressSource,
  findAlternate,
  lastPathSegment,
  plainText,
  searchKey,
} from '../../api/_lib/content/wordpress.js';

const SITE = 'https://gokitch.com';
const AR_SLUG = '%d9%83%d9%81%d8%aa%d8%a9-%d8%a7%d9%84%d8%af%d8%ac%d8%a7%d8%ac';
const AR_RECIPE_URL = `${SITE}/ar/recipe/${AR_SLUG}/`;
const EN_RECIPE_URL = `${SITE}/recipe/swedish-chicken-meatballs/`;

type Route = (url: URL, init: RequestInit) => Response | undefined;

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } });

/** A page whose <head> names its translations, padded past one chunk. */
const page = (alternates: Record<string, string>) =>
  new Response(
    `<!DOCTYPE html><html><head><title>x</title>${Object.entries(alternates)
      .map(([lang, href]) => `<link rel="alternate" hreflang="${lang}" href="${href}" />`)
      .join('')}</head><body>${'x'.repeat(10_000)}</body></html>`,
    { headers: { 'Content-Type': 'text/html' } },
  );

/** A fake gokitch.com: answers the routes given, 404s everything else. */
function fakeSite(...routes: Route[]) {
  const requests: { url: URL; init: RequestInit }[] = [];
  const fetchFake = (async (input: string | URL | Request, init: RequestInit = {}) => {
    const url = new URL(String(input));
    requests.push({ url, init });
    for (const route of routes) {
      const res = route(url, init);
      if (res) return res;
    }
    return json({ code: 'rest_no_route' }, 404);
  }) as typeof fetch;
  return { fetch: fetchFake, requests };
}

const LOGIN = { user: 'p.user', password: 'pw' };
const BASIC = `Basic ${Buffer.from('p.user:pw').toString('base64')}`;
const authOf = (request: { init: RequestInit }) => new Headers(request.init.headers).get('Authorization');

const source = (site: ReturnType<typeof fakeSite>, apiLogin = null as null | { user: string; password: string }) =>
  createWordPressSource({ siteUrl: SITE, apiLogin, fetch: site.fetch });

describe('recipes (the app\'s search)', () => {
  it('finds recipes in English with 150px thumbnails and plain titles', async () => {
    const site = fakeSite((url) =>
      url.pathname === '/wp-json/wp/v2/search'
        ? json([
            {
              id: 25601,
              title: 'Meatballs &#8211; Swedish &amp; Kofta',
              subtype: 'recipe',
              thumbnail_url: `${SITE}/wp-content/uploads/2025/07/Meatballs.jpg`,
            },
            { id: 'not-a-number', title: 'dropped' },
            { id: 9, title: 'A page, not a recipe', subtype: 'page' },
          ])
        : undefined,
    );
    const items = await source(site, LOGIN).search('recipe', 'en', ' meatballs ');
    expect(items).toEqual([
      {
        id: '25601',
        title: 'Meatballs – Swedish & Kofta',
        imageUrl: `${SITE}/wp-content/uploads/2025/07/Meatballs-150x150.jpg`,
        taxonomy: null,
      },
    ]);
    const query = site.requests[0]!.url.searchParams;
    expect(query.get('search')).toBe('meatballs');
    expect(query.get('wpml_language')).toBe('en');
    // Public endpoint: the login only goes where it's needed.
    expect(authOf(site.requests[0]!)).toBeNull();
  });

  it('asks for Arabic with wpml_language, as the app does', async () => {
    const site = fakeSite((url) =>
      url.pathname === '/wp-json/wp/v2/search' && url.searchParams.get('wpml_language') === 'ar'
        ? json([{ id: 27790, title: 'فتة الدجاج', subtype: 'recipe' }])
        : undefined,
    );
    const [item] = await source(site).search('recipe', 'ar', 'دجاج');
    expect(item).toMatchObject({ id: '27790', title: 'فتة الدجاج', imageUrl: null });
  });

  it("doesn't search recipes for fewer than two characters", async () => {
    const site = fakeSite();
    expect(await source(site).search('recipe', 'en', 'a')).toEqual([]);
    expect(site.requests).toHaveLength(0);
  });

  it('ignores thumbnails hosted off the site', async () => {
    const site = fakeSite(() =>
      json([{ id: 1, title: 'x', thumbnail_url: 'https://evil.test/a.jpg' }]),
    );
    const [item] = await source(site).search('recipe', 'en', 'xx');
    expect(item!.imageUrl).toBeNull();
  });
});

describe('categories (kitch/category/terms)', () => {
  const termsRoute: Route = (url) => {
    if (url.pathname !== '/wp-json/kitch/category/terms') return undefined;
    const lang = url.searchParams.get('wpml_language');
    switch (url.searchParams.get('taxonomy_term')) {
      case 'occasion':
        return json({
          category: 'occasion',
          terms:
            lang === 'ar'
              ? [{ id: 434, name: 'دجاج', image: '' }]
              : [
                  { id: 316, name: 'Chicken', image: `${SITE}/wp-content/uploads/c.png` },
                  { id: '315', name: 'Pasta', image: '' },
                ],
        });
      case 'recipe-cuisine':
        return json({ category: 'recipe-cuisine', terms: [{ id: 124, name: 'Egyptian' }] });
      default:
        return json({ category: '', terms: [] });
    }
  };

  it('needs the Kitch API login', async () => {
    const site = fakeSite(termsRoute);
    await expect(source(site).search('category', 'en', '')).rejects.toEqual(
      new ContentError('kitch_login_missing'),
    );
    expect(site.requests).toHaveLength(0);
  });

  it('lists every taxonomy, taking turns so each shows near the top', async () => {
    const site = fakeSite(termsRoute);
    const items = await source(site, LOGIN).search('category', 'en', '');
    expect(items.map((item) => [item.id, item.taxonomy])).toEqual([
      ['316', 'occasion'],
      ['124', 'recipe-cuisine'],
      ['315', 'occasion'],
    ]);
    expect(items[0]!.imageUrl).toBe(`${SITE}/wp-content/uploads/c-150x150.png`);
    expect(site.requests).toHaveLength(5);
    expect(site.requests.every((r) => authOf(r) === BASIC)).toBe(true);
  });

  it('filters by name and reuses the lists', async () => {
    const site = fakeSite(termsRoute);
    const categories = source(site, LOGIN);
    await categories.search('category', 'en', '');
    const items = await categories.search('category', 'en', 'egy');
    expect(items.map((item) => item.title)).toEqual(['Egyptian']);
    expect(site.requests).toHaveLength(5);
  });

  it('asks for Arabic terms with wpml_language', async () => {
    const items = await source(fakeSite(termsRoute), LOGIN).search('category', 'ar', 'دجاج');
    expect(items).toEqual([{ id: '434', title: 'دجاج', imageUrl: null, taxonomy: 'occasion' }]);
  });
});

describe('brands (kitch/pageSections/all-brands-page)', () => {
  const brandsRoute: Route = (url) =>
    url.pathname === '/wp-json/kitch/pageSections/all-brands-page'
      ? json([
          { id: 843, name: 'Maggi', slug: 'maggi', image_url: `${SITE}/wp-content/uploads/maggi.png` },
          { id: 840, name: 'Al Doha Spices', slug: 'el-doha-spices', image_url: 'al_doha_logo.jpeg' },
        ])
      : undefined;

  it('lists brands with the login and filters by name', async () => {
    const site = fakeSite(brandsRoute);
    const items = await source(site, LOGIN).search('brand', 'en', 'mag');
    expect(items).toEqual([
      { id: '843', title: 'Maggi', imageUrl: `${SITE}/wp-content/uploads/maggi.png`, taxonomy: null },
    ]);
    expect(site.requests[0]!.url.searchParams.get('wpml_language')).toBe('en');
    expect(authOf(site.requests[0]!)).toBe(BASIC);
  });

  it('drops logos that are not full site URLs', async () => {
    const items = await source(fakeSite(brandsRoute), LOGIN).search('brand', 'en', 'doha');
    expect(items[0]!.imageUrl).toBeNull();
  });

  it('reports a refused login apart from an outage', async () => {
    const refused = fakeSite(() => json({ code: 'incorrect_password' }, 401));
    await expect(source(refused, LOGIN).search('brand', 'en', '')).rejects.toEqual(
      new ContentError('kitch_login_rejected'),
    );
    const down = fakeSite(() => json({ code: 'oops' }, 500));
    await expect(source(down, LOGIN).search('brand', 'en', '')).rejects.toEqual(
      new ContentError('upstream'),
    );
  });
});

describe('chefs', () => {
  const chefsRoute: Route = (url) =>
    url.pathname === '/wp-json/kitch/getChefs'
      ? json(
          url.searchParams.get('wpml_language') === 'ar'
            ? [{ id: '77', title: 'هبة أبو الخير', image: null }]
            : [
                { id: '77', title: 'Heba Abo Elkheir', image: `${SITE}/u/77.jpg` },
                { id: 25, title: 'Omar Shabrawy' },
              ],
        )
      : undefined;

  it('needs the Kitch API login', async () => {
    await expect(source(fakeSite(chefsRoute)).search('chef', 'en', '')).rejects.toEqual(
      new ContentError('kitch_login_missing'),
    );
  });

  it('lists chefs with Basic auth, filters by name, and caches the list', async () => {
    const site = fakeSite(chefsRoute);
    const chefs = source(site, { user: 'p.user', password: 'pw' });
    expect((await chefs.search('chef', 'en', 'heba')).map((c) => c.id)).toEqual(['77']);
    expect((await chefs.search('chef', 'en', '')).map((c) => c.id)).toEqual(['77', '25']);
    expect(site.requests).toHaveLength(1);
    const auth = new Headers(site.requests[0]!.init.headers).get('Authorization');
    expect(auth).toBe(`Basic ${Buffer.from('p.user:pw').toString('base64')}`);
  });

  it('matches Arabic names whatever the alef or hamza', async () => {
    const site = fakeSite(chefsRoute);
    const items = await source(site, { user: 'u', password: 'p' }).search('chef', 'ar', 'ابو');
    expect(items.map((c) => c.id)).toEqual(['77']);
  });

  it('pairs a chef with the same id in both languages', async () => {
    const pair = await source(fakeSite(chefsRoute), { user: 'u', password: 'p' }).pair(
      'chef',
      'en',
      '77',
      null,
    );
    expect(pair.en).toMatchObject({ id: '77', title: 'Heba Abo Elkheir' });
    expect(pair.ar).toMatchObject({ id: '77', title: 'هبة أبو الخير' });
  });
});

describe('pair', () => {
  const recipeRoutes: Route[] = [
    (url) =>
      url.pathname.endsWith('/wp/v2/recipe/25601')
        ? json({ id: 25601, link: EN_RECIPE_URL, title: { rendered: 'Swedish Meatballs' } })
        : undefined,
    (url) =>
      url.pathname.endsWith('/wp/v2/recipe/25627')
        ? json({ id: 25627, link: AR_RECIPE_URL, title: { rendered: 'كفتة الدجاج' } })
        : undefined,
    (url) => (url.toString() === EN_RECIPE_URL ? page({ ar: AR_RECIPE_URL, en: EN_RECIPE_URL }) : undefined),
    (url) => (url.toString() === AR_RECIPE_URL ? page({ ar: AR_RECIPE_URL, en: EN_RECIPE_URL }) : undefined),
    (url) => {
      if (url.pathname === '/ar/wp-json/wp/v2/recipe' && url.searchParams.get('slug') === 'كفتة-الدجاج') {
        return json([{ id: 25627, link: AR_RECIPE_URL, title: { rendered: 'كفتة الدجاج' } }]);
      }
      if (url.pathname === '/wp-json/wp/v2/recipe' && url.searchParams.get('slug') === 'swedish-chicken-meatballs') {
        return json([{ id: 25601, link: EN_RECIPE_URL, title: { rendered: 'Swedish Meatballs' } }]);
      }
      return undefined;
    },
  ];

  it('finds the Arabic version of an English recipe from the page tags', async () => {
    const pair = await source(fakeSite(...recipeRoutes)).pair('recipe', 'en', '25601', null);
    expect(pair.en).toMatchObject({ id: '25601', title: 'Swedish Meatballs' });
    expect(pair.ar).toMatchObject({ id: '25627', title: 'كفتة الدجاج' });
  });

  it('finds the English version of an Arabic recipe', async () => {
    const pair = await source(fakeSite(...recipeRoutes)).pair('recipe', 'ar', '25627', null);
    expect(pair.en?.id).toBe('25601');
    expect(pair.ar?.id).toBe('25627');
  });

  it('leaves the other language empty when the page has no translation', async () => {
    const site = fakeSite(recipeRoutes[0]!, (url) =>
      url.toString() === EN_RECIPE_URL ? page({ en: EN_RECIPE_URL }) : undefined,
    );
    const pair = await source(site).pair('recipe', 'en', '25601', null);
    expect(pair).toMatchObject({ en: { id: '25601' }, ar: null });
  });

  it('ignores translation links that leave the site', async () => {
    const site = fakeSite(recipeRoutes[0]!, (url) =>
      url.toString() === EN_RECIPE_URL ? page({ ar: 'https://evil.test/ar/recipe/x/' }) : undefined,
    );
    expect((await source(site).pair('recipe', 'en', '25601', null)).ar).toBeNull();
  });

  it('looks categories up in their taxonomy', async () => {
    const site = fakeSite(
      (url) =>
        url.pathname === '/wp-json/wp/v2/occasion/316'
          ? json({ id: 316, link: `${SITE}/occasion/chicken/`, name: 'Chicken' })
          : undefined,
      (url) =>
        url.pathname === '/occasion/chicken/'
          ? page({ ar: `${SITE}/ar/%D8%A7%D9%84%D9%85%D9%86%D8%A7%D8%B3%D8%A8%D8%A9/%d8%af%d8%ac%d8%a7%d8%ac/` })
          : undefined,
      (url) =>
        url.pathname === '/ar/wp-json/wp/v2/occasion' && url.searchParams.get('slug') === 'دجاج'
          ? json([{ id: 434, link: `${SITE}/ar/المناسبة/%d8%af%d8%ac%d8%a7%d8%ac/`, name: 'دجاج' }])
          : undefined,
    );
    const pair = await source(site).pair('category', 'en', '316', 'occasion');
    expect(pair.en).toEqual({ id: '316', title: 'Chicken', imageUrl: null, taxonomy: 'occasion' });
    expect(pair.ar).toEqual({ id: '434', title: 'دجاج', imageUrl: null, taxonomy: 'occasion' });
  });

  it('reports content that does not exist', async () => {
    await expect(source(fakeSite()).pair('brand', 'en', '1139', null)).rejects.toEqual(
      new ContentError('content_not_found'),
    );
  });
});

describe('helpers', () => {
  it('reads hreflang alternates in any attribute order', () => {
    const html = `<link href="https://gokitch.com/ar/x/" hreflang="ar" rel="alternate">
      <link rel='alternate' hreflang='en' href='https://gokitch.com/x/?a=1&amp;b=2'>`;
    expect(findAlternate(html, 'ar')).toBe('https://gokitch.com/ar/x/');
    expect(findAlternate(html, 'en')).toBe('https://gokitch.com/x/?a=1&b=2');
    expect(findAlternate('<link rel="stylesheet" hreflang="ar" href="a.css">', 'ar')).toBeNull();
  });

  it('decodes Arabic slugs', () => {
    expect(lastPathSegment(AR_RECIPE_URL)).toBe('كفتة-الدجاج');
  });

  it('turns HTML titles into text', () => {
    expect(plainText('<em>Fish</em> &amp; Chips&#8217; &#x2013; ok')).toBe('Fish & Chips’ – ok');
  });

  it('folds Arabic letter variants for search', () => {
    expect(searchKey('أبو')).toBe(searchKey('ابو'));
    expect(searchKey('Heba')).toBe('heba');
  });
});
