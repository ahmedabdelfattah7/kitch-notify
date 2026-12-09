import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/features/campaigns/data/models/content_item_dto.dart';
import 'package:kitch_notify/features/campaigns/data/models/tap_target_dto.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/content_item.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/tap_target.dart';

import '../../helpers/content_fakes.dart';

void main() {
  group('contentItemsFromJson', () {
    test('reads items and drops malformed ones', () {
      final items = contentItemsFromJson({
        'items': [
          {
            'id': '124',
            'title': ' Egyptian ',
            'imageUrl': 'https://gokitch.com/a-150x150.jpg',
            'taxonomy': 'recipe-cuisine',
          },
          {'id': 'not-a-number', 'title': 'Bad id'},
          {'id': '5', 'title': '   '},
          {'id': '6', 'title': 'Plain http image', 'imageUrl': 'http://x/y'},
          'not an object',
        ],
      });

      expect(items, const [
        ContentItem(
          id: '124',
          title: 'Egyptian',
          imageUrl: 'https://gokitch.com/a-150x150.jpg',
          taxonomy: CategoryTaxonomy.cuisine,
        ),
        ContentItem(id: '6', title: 'Plain http image'),
      ]);
    });

    test('rejects a body without items', () {
      expect(() => contentItemsFromJson({'error': 'x'}), throwsFormatException);
    });
  });

  group('contentPairFromJson', () {
    test('keeps a missing language as null', () {
      final pair = contentPairFromJson({
        'en': {'id': '27795', 'title': 'Mexican Chicken Fattah'},
        'ar': null,
      });

      expect(pair.en, fattahEn);
      expect(pair[ContentLanguage.ar], isNull);
    });

    test('rejects a body without both languages', () {
      expect(() => contentPairFromJson({'en': null}), throwsFormatException);
    });
  });

  group('tapTargetToJson', () {
    test('fixed screens', () {
      expect(tapTargetToJson(const TapTarget(TapDestination.home)), {
        'kind': 'home',
      });
      expect(tapTargetToJson(const TapTarget(TapDestination.favourites)), {
        'kind': 'favourites',
      });
    });

    test('a recipe in both languages', () {
      expect(
        tapTargetToJson(
          const TapTarget(TapDestination.recipe, en: fattahEn, ar: fattahAr),
        ),
        {
          'kind': 'recipe',
          'en': {'id': '27795'},
          'ar': {'id': '27796'},
        },
      );
    });

    test('a category carries its taxonomy and titles', () {
      expect(
        tapTargetToJson(
          const TapTarget(
            TapDestination.category,
            en: egyptianEn,
            ar: egyptianAr,
          ),
        ),
        {
          'kind': 'category',
          'taxonomy': 'recipe-cuisine',
          'en': {'id': '124', 'title': 'Egyptian'},
          'ar': {'id': '160', 'title': 'مصري'},
        },
      );
    });

    test('a chef has one id; no pick opens the list', () {
      const chef = ContentItem(id: '42', title: 'Chef Sara');
      expect(tapTargetToJson(const TapTarget(TapDestination.chef, ar: chef)), {
        'kind': 'chef',
        'id': '42',
      });
      expect(tapTargetToJson(const TapTarget(TapDestination.brand)), {
        'kind': 'brand',
        'en': null,
        'ar': null,
      });
    });
  });
}
