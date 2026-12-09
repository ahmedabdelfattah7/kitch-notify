/** Kitch content a notification can open, looked up on gokitch.com. */
export const CONTENT_KINDS = ['recipe', 'category', 'chef', 'brand'] as const;
export type ContentKind = (typeof CONTENT_KINDS)[number];

export const LANGS = ['en', 'ar'] as const;
export type Lang = (typeof LANGS)[number];

/**
 * The recipe taxonomies the app's recipes list can be filtered by (its
 * `taxonomyTerm`). Each is a WordPress REST base on gokitch.com.
 */
export const CATEGORY_TAXONOMIES = [
  'occasion',
  'recipe-course',
  'recipe-cuisine',
  'recipe-dietary',
  'recipe-cooking-method',
] as const;
export type CategoryTaxonomy = (typeof CATEGORY_TAXONOMIES)[number];

export interface ContentItem {
  /** WordPress id, as a string (it goes into the FCM data map as one). */
  id: string;
  title: string;
  /** A small https thumbnail on gokitch.com, when there is one. */
  imageUrl: string | null;
  /** For categories: which taxonomy the term belongs to. */
  taxonomy: CategoryTaxonomy | null;
}

/** The same content in both app languages; null when it has no version there. */
export interface ContentPair {
  en: ContentItem | null;
  ar: ContentItem | null;
}

/** Looks content up for the "When tapped, open" picker. */
export interface ContentSource {
  /** Searches [kind] in one language. An empty [query] lists popular items. */
  search(kind: ContentKind, lang: Lang, query: string): Promise<ContentItem[]>;
  /**
   * Finds [id] (in [lang]) and its version in the other language.
   * Throws [ContentError] `content_not_found` when [id] doesn't exist.
   */
  pair(kind: ContentKind, lang: Lang, id: string, taxonomy: CategoryTaxonomy | null): Promise<ContentPair>;
}

export type ContentErrorCode =
  /** Categories, brands and chefs need the Kitch API login (KITCH_API_USER / KITCH_API_PASSWORD). */
  | 'kitch_login_missing'
  /** gokitch.com refused that login. */
  | 'kitch_login_rejected'
  /** gokitch.com failed, timed out, or answered something unexpected. */
  | 'upstream'
  | 'content_not_found';

/** A content lookup failure; its code is safe to return and log. */
export class ContentError extends Error {
  override name = 'ContentError';
  constructor(readonly code: ContentErrorCode) {
    super(code);
  }
}
