import '../../domain/entities/content_item.dart';

/// Parses a `GET /api/content/search` body. Throws [FormatException] when it
/// doesn't match the contract; malformed entries are dropped.
List<ContentItem> contentItemsFromJson(Map<String, Object?> json) =>
    switch (json) {
      {'items': final List<Object?> items} => [
        for (final item in items)
          if (contentItemOrNull(item) case final ContentItem parsed) parsed,
      ],
      _ => throw const FormatException('Unexpected search response'),
    };

/// Parses a `GET /api/content/pair` body.
ContentPair contentPairFromJson(Map<String, Object?> json) {
  if (!json.containsKey('en') || !json.containsKey('ar')) {
    throw const FormatException('Unexpected pair response');
  }
  return ContentPair(
    en: contentItemOrNull(json['en']),
    ar: contentItemOrNull(json['ar']),
  );
}

final _wordPressId = RegExp(r'^\d{1,12}$');

/// One content item, or null when [json] isn't a valid one.
ContentItem? contentItemOrNull(Object? json) => switch (json) {
  {'id': final String id, 'title': final String title}
      when _wordPressId.hasMatch(id) && title.trim().isNotEmpty =>
    ContentItem(
      id: id,
      title: title.trim(),
      imageUrl: switch (json['imageUrl']) {
        final String url when url.startsWith('https://') => url,
        _ => null,
      },
      taxonomy: switch (json['taxonomy']) {
        final String slug => CategoryTaxonomy.fromSlug(slug),
        _ => null,
      },
    ),
  _ => null,
};

/// The JSON the API accepts for a picked item (`picked.en` / `picked.ar`).
Map<String, Object?> contentItemToJson(ContentItem item) => {
  'id': item.id,
  'title': item.title.length <= 160 ? item.title : item.title.substring(0, 160),
  'imageUrl': item.imageUrl,
  'taxonomy': item.taxonomy?.slug,
};
