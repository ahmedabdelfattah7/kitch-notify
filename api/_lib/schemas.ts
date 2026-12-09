import { z } from 'zod';

import { CATEGORY_TAXONOMIES } from './content/types.js';

/** Request bodies are small; anything bigger is refused before parsing. */
export const MAX_BODY_BYTES = 16 * 1024;

/** Client-created ids: UUID v4. */
export const ClientId = z
  .string()
  .regex(/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/);

export const AudienceSchema = z.enum(['all', 'android', 'ios']);

const isHttps = (value: string) => {
  try {
    return new URL(value).protocol === 'https:';
  } catch {
    return false;
  }
};

/** An https URL, or null when absent or empty. */
export const ImageUrl = z
  .string()
  .trim()
  .max(1000)
  .nullish()
  .transform((value) => (value ? value : null))
  .refine((value) => value === null || isHttps(value), 'must be an https URL');

const PickedItemSchema = z.object({
  id: z.string().regex(/^\d{1,12}$/),
  title: z.string().trim().min(1).max(160),
  imageUrl: ImageUrl,
  taxonomy: z.enum(CATEGORY_TAXONOMIES).nullish().transform((value) => value ?? null),
});

/** What the picker showed; optional, defaults to nothing picked. */
export const PickedSchema = z
  .object({
    en: PickedItemSchema.nullish().transform((value) => value ?? null),
    ar: PickedItemSchema.nullish().transform((value) => value ?? null),
  })
  .nullish()
  .transform((value) => value ?? { en: null, ar: null });

/** What people see in a sent notification. */
export const PushContentSchema = z.object({
  title: z.string().trim().min(1).max(120),
  body: z.string().trim().min(1).max(1000),
  imageUrl: ImageUrl,
});

/** A template's text, which may still be empty. */
export const DraftContentSchema = z.object({
  title: z.string().trim().max(120).default(''),
  body: z.string().trim().max(1000).default(''),
  imageUrl: ImageUrl,
});

/** Reads a JSON body; null when it isn't JSON. */
export async function jsonBody(req: { json(): Promise<unknown> }): Promise<unknown> {
  try {
    return await req.json();
  } catch {
    return null;
  }
}
