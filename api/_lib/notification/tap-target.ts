import { z } from 'zod';

import { CATEGORY_TAXONOMIES } from '../content/types.js';

/**
 * Where the Kitch app goes when a user taps the notification, and the FCM
 * `data` map that gets it there. The keys mirror the app's
 * `NotificationNavigator` (Kitch-App lib/notifications/notification_navigator.dart):
 *
 * - `type` picks the screen: recipe, category, chef, brand or favourite.
 * - `<x>Id_en` / `<x>Id_ar` are read for the user's app language, falling
 *   back to the plain `<x>Id`. English and Arabic content have different
 *   WordPress ids (WPML), except chefs, which are users with one id.
 * - Without an id the app opens that type's list screen; an empty map (or an
 *   unknown type) opens home.
 */

const Id = z.string().regex(/^\d{1,12}$/, 'id must be a WordPress id');
const Title = z.string().trim().min(1).max(160);

const Localized = z.object({ id: Id, title: Title.optional() });
const Pair = {
  en: Localized.nullable().default(null),
  ar: Localized.nullable().default(null),
};

export const TapTargetSchema = z
  .discriminatedUnion('kind', [
    z.object({ kind: z.literal('home') }),
    z.object({ kind: z.literal('favourites') }),
    z.object({ kind: z.literal('recipe'), ...Pair }),
    z.object({ kind: z.literal('brand'), ...Pair }),
    z.object({ kind: z.literal('chef'), id: Id.nullable().default(null) }),
    z.object({
      kind: z.literal('category'),
      taxonomy: z.enum(CATEGORY_TAXONOMIES).nullable().default(null),
      ...Pair,
    }),
  ])
  .superRefine((target, ctx) => {
    if (target.kind !== 'category') return;
    const picked = target.en !== null || target.ar !== null;
    if (picked && target.taxonomy === null) {
      ctx.addIssue({ code: 'custom', path: ['taxonomy'], message: 'required with a category' });
    }
    if (picked && !(target.en?.title ?? target.ar?.title)) {
      ctx.addIssue({ code: 'custom', path: ['en'], message: 'a category needs a title' });
    }
  });

export type TapTarget = z.infer<typeof TapTargetSchema>;
export type NotificationData = Record<string, string>;

type Localized = z.infer<typeof Localized>;

/** Adds `<key>_en`, `<key>_ar` and a plain `<key>` fallback for older apps. */
function putLocalized(
  data: NotificationData,
  key: string,
  en: string | undefined,
  ar: string | undefined,
) {
  if (en !== undefined) data[`${key}_en`] = en;
  if (ar !== undefined) data[`${key}_ar`] = ar;
  const fallback = en ?? ar;
  if (fallback !== undefined) data[key] = fallback;
}

function putPair(data: NotificationData, key: string, en: Localized | null, ar: Localized | null) {
  putLocalized(data, key, en?.id, ar?.id);
}

/** Builds the FCM data map for [target]. Every value is a string, as FCM requires. */
export function buildNotificationData(target: TapTarget): NotificationData {
  const data: NotificationData = {};
  switch (target.kind) {
    case 'home':
      return data;
    case 'favourites':
      data['type'] = 'favourite';
      return data;
    case 'recipe':
      data['type'] = 'recipe';
      putPair(data, 'recipeId', target.en, target.ar);
      return data;
    case 'brand':
      data['type'] = 'brand';
      putPair(data, 'brandId', target.en, target.ar);
      return data;
    case 'chef':
      data['type'] = 'chef';
      if (target.id !== null) data['chefId'] = target.id;
      return data;
    case 'category':
      data['type'] = 'category';
      if (target.en === null && target.ar === null) return data;
      putPair(data, 'categoryId', target.en, target.ar);
      // The recipes list filters by this taxonomy; categoryId is its termSlug.
      data['taxonomyTerm'] = target.taxonomy ?? '';
      putLocalized(data, 'title', target.en?.title, target.ar?.title);
      return data;
  }
}
