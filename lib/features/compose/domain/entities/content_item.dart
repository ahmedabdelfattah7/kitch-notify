import 'package:flutter/foundation.dart' show immutable;

/// Kitch content a notification can open.
enum ContentKind { recipe, category, chef, brand }

/// The Kitch app's two languages. English and Arabic content have different
/// ids on gokitch.com, except chefs.
enum ContentLanguage {
  en,
  ar;

  ContentLanguage get other => this == en ? ar : en;
}

/// The recipe taxonomies a category can belong to (its `taxonomyTerm`).
enum CategoryTaxonomy {
  occasion('occasion'),
  course('recipe-course'),
  cuisine('recipe-cuisine'),
  dietary('recipe-dietary'),
  cookingMethod('recipe-cooking-method');

  const CategoryTaxonomy(this.slug);

  /// The WordPress taxonomy name the app and the API use.
  final String slug;

  static CategoryTaxonomy? fromSlug(String? slug) =>
      values.where((taxonomy) => taxonomy.slug == slug).firstOrNull;
}

/// One recipe, category, chef or brand in one language.
@immutable
final class ContentItem {
  const ContentItem({
    required this.id,
    required this.title,
    this.imageUrl,
    this.taxonomy,
  });

  /// The WordPress id, kept as a string as it travels in the push data.
  final String id;
  final String title;

  /// A small thumbnail on gokitch.com, when there is one.
  final String? imageUrl;

  /// Set for categories only.
  final CategoryTaxonomy? taxonomy;

  ContentItem withImage(String? url) => ContentItem(
    id: id,
    title: title,
    imageUrl: url ?? imageUrl,
    taxonomy: taxonomy,
  );

  @override
  bool operator ==(Object other) =>
      other is ContentItem &&
      other.id == id &&
      other.title == title &&
      other.imageUrl == imageUrl &&
      other.taxonomy == taxonomy;

  @override
  int get hashCode => Object.hash(id, title, imageUrl, taxonomy);

  @override
  String toString() => 'ContentItem($id, $title)';
}

/// The same content in both app languages; null where it has no version.
final class ContentPair {
  const ContentPair({this.en, this.ar});

  final ContentItem? en;
  final ContentItem? ar;

  ContentItem? operator [](ContentLanguage language) =>
      language == ContentLanguage.en ? en : ar;
}
