import { readContentConfig } from '../env.js';
import type { ContentSource } from './types.js';
import { createWordPressSource } from './wordpress.js';

/**
 * The gokitch.com content source, configured on first use so a bad env
 * fails requests (with a logged ConfigError), not the cold start.
 */
export function liveContentSource(): ContentSource {
  let source: ContentSource | undefined;
  const get = () => (source ??= createWordPressSource(readContentConfig()));
  return {
    search: (kind, lang, query) => get().search(kind, lang, query),
    pair: (kind, lang, id, taxonomy) => get().pair(kind, lang, id, taxonomy),
  };
}
