import { describe, expect, it } from 'vitest';

import {
  buildNotificationData,
  TapTargetSchema,
} from '../../api/_lib/notification/tap-target.js';

const build = (target: unknown) => buildNotificationData(TapTargetSchema.parse(target));

describe('buildNotificationData', () => {
  it('opens home with an empty data map', () => {
    expect(build({ kind: 'home' })).toEqual({});
  });

  it('opens favourites', () => {
    expect(build({ kind: 'favourites' })).toEqual({ type: 'favourite' });
  });

  it('sends both language ids for a recipe, with the English id as fallback', () => {
    expect(
      build({ kind: 'recipe', en: { id: '25601' }, ar: { id: '25627' } }),
    ).toEqual({
      type: 'recipe',
      recipeId_en: '25601',
      recipeId_ar: '25627',
      recipeId: '25601',
    });
  });

  it('falls back to the Arabic id when there is no English version', () => {
    expect(build({ kind: 'brand', en: null, ar: { id: '992' } })).toEqual({
      type: 'brand',
      brandId_ar: '992',
      brandId: '992',
    });
  });

  it('opens a list screen when no item is picked', () => {
    expect(build({ kind: 'recipe' })).toEqual({ type: 'recipe' });
    expect(build({ kind: 'chef', id: null })).toEqual({ type: 'chef' });
    expect(build({ kind: 'category' })).toEqual({ type: 'category' });
  });

  it('sends one chef id for both languages', () => {
    expect(build({ kind: 'chef', id: '77' })).toEqual({ type: 'chef', chefId: '77' });
  });

  it('sends a category with its taxonomy and titles in both languages', () => {
    expect(
      build({
        kind: 'category',
        taxonomy: 'occasion',
        en: { id: '316', title: 'Chicken' },
        ar: { id: '434', title: 'دجاج' },
      }),
    ).toEqual({
      type: 'category',
      categoryId_en: '316',
      categoryId_ar: '434',
      categoryId: '316',
      taxonomyTerm: 'occasion',
      title_en: 'Chicken',
      title_ar: 'دجاج',
      title: 'Chicken',
    });
  });

  it('makes every value a string', () => {
    const data = build({ kind: 'recipe', en: { id: '1' }, ar: { id: '2' } });
    expect(Object.values(data).every((value) => typeof value === 'string')).toBe(true);
  });
});

describe('TapTargetSchema', () => {
  it('rejects ids that are not WordPress ids', () => {
    expect(TapTargetSchema.safeParse({ kind: 'recipe', en: { id: '12; drop' } }).success).toBe(false);
    expect(TapTargetSchema.safeParse({ kind: 'chef', id: '' }).success).toBe(false);
  });

  it('requires a taxonomy and a title for a picked category', () => {
    expect(
      TapTargetSchema.safeParse({ kind: 'category', en: { id: '316', title: 'Chicken' } }).success,
    ).toBe(false);
    expect(
      TapTargetSchema.safeParse({ kind: 'category', taxonomy: 'occasion', en: { id: '316' } })
        .success,
    ).toBe(false);
  });

  it('rejects unknown destinations and taxonomies', () => {
    expect(TapTargetSchema.safeParse({ kind: 'url', href: 'https://evil.test' }).success).toBe(false);
    expect(
      TapTargetSchema.safeParse({
        kind: 'category',
        taxonomy: 'post_tag',
        en: { id: '1', title: 'x' },
      }).success,
    ).toBe(false);
  });
});
