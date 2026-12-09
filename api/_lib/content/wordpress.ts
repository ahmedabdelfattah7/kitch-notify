import { z } from 'zod';

import {
  ContentError,
  type CategoryTaxonomy,
  CATEGORY_TAXONOMIES,
  type ContentItem,
  type ContentKind,
  type ContentPair,
  type ContentSource,
  type Lang,
} from './types.js';

/**
 * Content lookups against the Kitch WordPress site (gokitch.com, WPML),
 * through the endpoints the Kitch mobile app itself calls
 * (Kitch-App lib/core/api/end_points.dart), so ids and names match the app:
 *
 * - Recipes: `wp/v2/search?search=…&wpml_language=…` (public).
 * - Categories: `kitch/category/terms?taxonomy_term=…`, one call per taxonomy.
 * - Brands: `kitch/pageSections/all-brands-page`.
 * - Chefs: `kitch/getChefs`.
 *
 * The `kitch/` endpoints need the app's API login, so the login is sent to
 * them only. Their lists are short: each is kept for ten minutes per language
 * and filtered here as the user types.
 *
 * WPML doesn't expose translations over REST, so [ContentSource.pair] reads
 * the `<link rel="alternate" hreflang="…">` tag every page carries (in the
 * first few KB), then looks the other-language slug up over public REST.
 */
export interface WordPressOptions {
  /** e.g. `https://gokitch.com`, no trailing slash. */
  siteUrl: string;
  /** The Kitch app's API login; categories, brands and chefs need it. */
  apiLogin: { user: string; password: string } | null;
  fetch?: typeof fetch;
  timeoutMs?: number;
  now?: () => number;
}

const USER_AGENT = 'KitchNotify/1.0';
/** WordPress error codes for a refused login. */
const LOGIN_REFUSED = /"code":"(rest_forbidden|incorrect_password|invalid_username|invalid_email)"/;
/** How long a category, brand or chef list is reused. */
const LIST_CACHE_MS = 10 * 60 * 1000;
/** Stop reading a page after this many bytes if the tags weren't found. */
const MAX_HEAD_BYTES = 256 * 1024;

const WpId = z.number().int().positive();
/** The kitch/ endpoints send ids as numbers or numeric strings. */
const NumericId = z.union([z.string().regex(/^\d{1,12}$/), WpId]).transform(String);
const SearchHit = z.object({
  id: WpId,
  title: z.string(),
  subtype: z.string().optional(),
  thumbnail_url: z.string().nullish(),
});
/** `kitch/category/terms`: `{ category, terms: [{ id, name, image }] }`. */
const CategoryTerm = z.object({ id: NumericId, name: z.string(), image: z.string().nullish() });
/** `kitch/pageSections/all-brands-page`: `[{ id, name, slug, image_url, … }]`. */
const Brand = z.object({ id: NumericId, name: z.string(), image_url: z.string().nullish() });
/** `kitch/getChefs`: `[{ id, title, image }]`. */
const Chef = z.object({ id: NumericId, title: z.string(), image: z.string().nullish() });
const LinkedEntry = z.object({
  id: WpId,
  link: z.string(),
  name: z.string().optional(),
  title: z.object({ rendered: z.string() }).optional(),
});

/** The list in [body]: the body itself, or its [field] (`{ terms: [...] }`). */
function listIn(body: unknown, field: string): unknown {
  if (Array.isArray(body)) return body;
  return body !== null && typeof body === 'object'
    ? (body as Record<string, unknown>)[field]
    : undefined;
}

/** Keeps the items that match [schema], dropping malformed ones. */
function parseList<T extends z.ZodType>(schema: T, body: unknown): z.infer<T>[] {
  if (!Array.isArray(body)) throw new ContentError('upstream');
  return body.flatMap((item) => {
    const parsed = schema.safeParse(item);
    return parsed.success ? [parsed.data] : [];
  });
}

const ENTITIES: Record<string, string> = {
  amp: '&',
  lt: '<',
  gt: '>',
  quot: '"',
  apos: "'",
  nbsp: ' ',
};

/** WordPress titles arrive HTML-escaped (`&#8211;`, `&amp;`) and may hold tags. */
export function plainText(html: string): string {
  return html
    .replace(/<[^>]*>/g, '')
    .replace(/&(#x[0-9a-f]+|#\d+|[a-z]+);/gi, (match, ref: string) => {
      if (ref.startsWith('#x') || ref.startsWith('#X')) {
        return String.fromCodePoint(Number.parseInt(ref.slice(2), 16));
      }
      if (ref.startsWith('#')) return String.fromCodePoint(Number.parseInt(ref.slice(1), 10));
      return ENTITIES[ref.toLowerCase()] ?? match;
    })
    .replace(/\s+/g, ' ')
    .trim();
}

/** Round-robin over [lists], so each one is represented near the top. */
function interleave<T>(lists: T[][]): T[] {
  const out: T[] = [];
  for (let i = 0; lists.some((list) => i < list.length); i++) {
    for (const list of lists) if (i < list.length) out.push(list[i]!);
  }
  return out;
}

/** Lower-cased, with Arabic letter variants folded, for forgiving matches. */
export function searchKey(text: string): string {
  return text
    .normalize('NFKC')
    .toLocaleLowerCase('en')
    .replace(/[ً-ٰٟ]/g, '') // harakat
    .replace(/[أإآ]/g, 'ا')
    .replace(/ة/g, 'ه')
    .replace(/ى/g, 'ي')
    .trim();
}

export function createWordPressSource(options: WordPressOptions): ContentSource {
  const site = new URL(options.siteUrl);
  const siteRoot = site.origin;
  const doFetch = options.fetch ?? fetch;
  const timeoutMs = options.timeoutMs ?? 8000;
  const now = options.now ?? Date.now;
  const listCache = new Map<string, { at: number; items: ContentItem[] }>();

  const langPrefix = (lang: Lang) => (lang === 'ar' ? '/ar' : '');

  function restUrl(lang: Lang, path: string, params: Record<string, string> = {}): string {
    const url = new URL(`${siteRoot}${langPrefix(lang)}/wp-json/${path}`);
    for (const [key, value] of Object.entries(params)) url.searchParams.set(key, value);
    return url.toString();
  }

  /** On the site (or one of its subdomains), over https. */
  function isSiteUrl(raw: string): URL | null {
    try {
      const url = new URL(raw);
      const host = url.hostname;
      const onSite = host === site.hostname || host.endsWith(`.${site.hostname}`);
      return url.protocol === 'https:' && onSite ? url : null;
    } catch {
      return null;
    }
  }

  /** The 150×150 crop WordPress generates, so a result list stays light. */
  function thumbnail(raw: string | null | undefined): string | null {
    if (!raw) return null;
    const url = isSiteUrl(raw);
    if (!url) return null;
    if (!/-\d+x\d+\.(jpe?g|png|webp)$/i.test(url.pathname)) {
      url.pathname = url.pathname.replace(/\.(jpe?g|png|webp)$/i, '-150x150.$1');
    }
    return url.toString();
  }

  async function request(url: string, init: RequestInit = {}): Promise<Response> {
    try {
      return await doFetch(url, {
        ...init,
        headers: { 'User-Agent': USER_AGENT, ...init.headers },
        signal: AbortSignal.timeout(timeoutMs),
        redirect: 'follow',
      });
    } catch {
      throw new ContentError('upstream');
    }
  }

  /** JSON from the site; null on 404; ContentError('upstream') otherwise. */
  async function getJson(url: string, init: RequestInit = {}): Promise<unknown> {
    const res = await request(url, {
      ...init,
      headers: { Accept: 'application/json', ...init.headers },
    });
    if (res.status === 404) return null;
    if (!res.ok) {
      const sentLogin = new Headers(init.headers).has('Authorization');
      const text = await res.text().catch(() => '');
      if (sentLogin && (res.status === 401 || res.status === 403 || LOGIN_REFUSED.test(text))) {
        throw new ContentError('kitch_login_rejected');
      }
      throw new ContentError('upstream');
    }
    try {
      return await res.json();
    } catch {
      throw new ContentError('upstream');
    }
  }

  /** A site image as is (logos and avatars are small already). */
  function siteImage(raw: string | null | undefined): string | null {
    return raw ? (isSiteUrl(raw)?.toString() ?? null) : null;
  }

  /** The app's login header. The kitch/ endpoints refuse requests without it. */
  function loginHeaders(): Record<string, string> {
    const login = options.apiLogin;
    if (!login) throw new ContentError('kitch_login_missing');
    const basic = Buffer.from(`${login.user}:${login.password}`).toString('base64');
    return { Authorization: `Basic ${basic}` };
  }

  /** A `kitch/` endpoint, called as the app calls it: language as a parameter. */
  async function getKitch(path: string, lang: Lang, params: Record<string, string> = {}): Promise<unknown> {
    const headers = loginHeaders();
    return getJson(restUrl('en', `kitch/${path}`, { ...params, wpml_language: lang }), { headers });
  }

  /** A short list, loaded at most once per [LIST_CACHE_MS]. */
  async function cachedList(key: string, load: () => Promise<ContentItem[]>): Promise<ContentItem[]> {
    const hit = listCache.get(key);
    if (hit && now() - hit.at < LIST_CACHE_MS) return hit.items;
    const items = await load();
    listCache.set(key, { at: now(), items });
    return items;
  }

  function byName(items: ContentItem[], query: string): ContentItem[] {
    const key = searchKey(query);
    return key ? items.filter((item) => searchKey(item.title).includes(key)) : items;
  }

  /** The app's recipe search: `wp/v2/search` with `wpml_language`. */
  async function searchRecipes(lang: Lang, query: string): Promise<ContentItem[]> {
    if (query.length < 2) return [];
    const body = await getJson(
      restUrl('en', 'wp/v2/search', {
        search: query,
        page: '1',
        per_page: '12',
        wpml_language: lang,
      }),
    );
    return parseList(SearchHit, body)
      .filter((hit) => (hit.subtype ?? 'recipe') === 'recipe')
      .map((hit) => ({
        id: String(hit.id),
        title: plainText(hit.title),
        imageUrl: thumbnail(hit.thumbnail_url),
        taxonomy: null,
      }));
  }

  /** One taxonomy's terms, as the app's category screens list them. */
  function categoryTerms(lang: Lang, taxonomy: CategoryTaxonomy): Promise<ContentItem[]> {
    return cachedList(`category:${taxonomy}:${lang}`, async () => {
      const body = await getKitch('category/terms', lang, { taxonomy_term: taxonomy });
      return parseList(CategoryTerm, listIn(body, 'terms')).map((term) => ({
        id: term.id,
        title: plainText(term.name),
        imageUrl: thumbnail(term.image),
        taxonomy,
      }));
    });
  }

  async function searchCategories(lang: Lang, query: string): Promise<ContentItem[]> {
    loginHeaders(); // Fail with the clear error before five requests.
    const results = await Promise.allSettled(
      CATEGORY_TAXONOMIES.map((taxonomy) => categoryTerms(lang, taxonomy)),
    );
    const lists = results.flatMap((r) => (r.status === 'fulfilled' ? [r.value] : []));
    if (lists.length === 0) {
      const reason = results.find((r) => r.status === 'rejected')?.reason;
      throw reason instanceof ContentError ? reason : new ContentError('upstream');
    }
    return interleave(lists.map((list) => byName(list, query))).slice(0, query ? 24 : 16);
  }

  /** The app's All brands page. */
  function brands(lang: Lang): Promise<ContentItem[]> {
    return cachedList(`brand:${lang}`, async () => {
      const body = await getKitch('pageSections/all-brands-page', lang, {
        page: '1',
        per_page: '100',
      });
      return parseList(Brand, listIn(body, 'brands')).map((brand) => ({
        id: brand.id,
        title: plainText(brand.name),
        imageUrl: siteImage(brand.image_url),
        taxonomy: null,
      }));
    });
  }

  /** The app's chefs list. */
  function chefs(lang: Lang): Promise<ContentItem[]> {
    return cachedList(`chef:${lang}`, async () => {
      const body = await getKitch('getChefs', lang, { page: '1', per_page: '100' });
      return parseList(Chef, listIn(body, 'data')).map((chef) => ({
        id: chef.id,
        title: plainText(chef.title),
        imageUrl: siteImage(chef.image),
        taxonomy: null,
      }));
    });
  }

  function languageOf(link: string): Lang {
    return isSiteUrl(link)?.pathname.startsWith('/ar/') ? 'ar' : 'en';
  }

  /**
   * The page's `hreflang` alternate for [lang], read from the start of the
   * page only. Null when the page has none or can't be read.
   */
  async function alternateLink(pageUrl: string, lang: Lang): Promise<string | null> {
    if (!isSiteUrl(pageUrl)) return null;
    let res: Response;
    try {
      res = await request(pageUrl, { headers: { Accept: 'text/html' } });
    } catch {
      return null;
    }
    if (!res.ok || !res.body) return null;

    const reader = res.body.getReader();
    const decoder = new TextDecoder();
    let html = '';
    try {
      while (html.length < MAX_HEAD_BYTES) {
        const { done, value } = await reader.read();
        if (done) break;
        html += decoder.decode(value, { stream: true });
        const href = findAlternate(html, lang);
        if (href) return isSiteUrl(href)?.toString() ?? null;
        if (html.includes('</head>')) break;
      }
      return null;
    } catch {
      return null;
    } finally {
      reader.cancel().catch(() => {});
    }
  }

  async function lookupBySlug(lang: Lang, restBase: string, slug: string): Promise<z.infer<typeof LinkedEntry> | null> {
    const body = await getJson(
      restUrl(lang, `wp/v2/${restBase}`, { slug, _fields: 'id,link,name,title' }),
    );
    return parseList(LinkedEntry, body ?? [])[0] ?? null;
  }

  function toItem(entry: z.infer<typeof LinkedEntry>, taxonomy: CategoryTaxonomy | null): ContentItem {
    return {
      id: String(entry.id),
      title: plainText(entry.title?.rendered ?? entry.name ?? ''),
      imageUrl: null,
      taxonomy,
    };
  }

  async function pairChef(id: string): Promise<ContentPair> {
    const [en, ar] = await Promise.all([chefs('en'), chefs('ar')]);
    const inEn = en.find((chef) => chef.id === id) ?? null;
    const inAr = ar.find((chef) => chef.id === id) ?? null;
    if (!inEn && !inAr) throw new ContentError('content_not_found');
    // A chef is one WordPress user: same id in both languages.
    return { en: inEn ?? { ...inAr!, imageUrl: null }, ar: inAr ?? { ...inEn!, imageUrl: null } };
  }

  return {
    async search(kind: ContentKind, lang: Lang, query: string) {
      const q = query.trim();
      switch (kind) {
        case 'recipe':
          return searchRecipes(lang, q);
        case 'category':
          return searchCategories(lang, q);
        case 'brand':
          return byName(await brands(lang), q);
        case 'chef':
          return byName(await chefs(lang), q);
      }
    },

    async pair(kind, lang, id, taxonomy) {
      if (kind === 'chef') return pairChef(id);
      const restBase = kind === 'category' ? taxonomy : kind;
      if (!restBase) throw new ContentError('content_not_found');

      const body = await getJson(
        restUrl(lang, `wp/v2/${restBase}/${id}`, { _fields: 'id,link,name,title' }),
      );
      if (body === null) throw new ContentError('content_not_found');
      const self = LinkedEntry.safeParse(body);
      if (!self.success) throw new ContentError('upstream');

      const selfLang = languageOf(self.data.link);
      const otherLang: Lang = selfLang === 'en' ? 'ar' : 'en';
      const selfItem = toItem(self.data, kind === 'category' ? taxonomy : null);

      let other: ContentItem | null = null;
      const alternate = await alternateLink(self.data.link, otherLang);
      const slug = alternate ? lastPathSegment(alternate) : null;
      if (slug) {
        try {
          const entry = await lookupBySlug(otherLang, restBase, slug);
          if (entry && languageOf(entry.link) === otherLang) {
            other = toItem(entry, kind === 'category' ? taxonomy : null);
          }
        } catch {
          other = null; // The picker lets the user search that language instead.
        }
      }

      return selfLang === 'en' ? { en: selfItem, ar: other } : { en: other, ar: selfItem };
    },
  };
}

/** The `href` of `<link rel="alternate" hreflang="[lang]">` in [html]. */
export function findAlternate(html: string, lang: Lang): string | null {
  for (const [tag] of html.matchAll(/<link\b[^>]*>/gi)) {
    if (!/\brel=["']alternate["']/i.test(tag)) continue;
    const hreflang = /\bhreflang=["']([^"']+)["']/i.exec(tag)?.[1];
    if (hreflang?.toLowerCase() !== lang) continue;
    const href = /\bhref=["']([^"']+)["']/i.exec(tag)?.[1];
    if (href) return href.replace(/&amp;/g, '&');
  }
  return null;
}

/** The decoded last path segment: a WordPress slug (Arabic ones are %-encoded). */
export function lastPathSegment(url: string): string | null {
  try {
    const segments = new URL(url).pathname.split('/').filter(Boolean);
    const last = segments.at(-1);
    return last ? decodeURIComponent(last) : null;
  } catch {
    return null;
  }
}
