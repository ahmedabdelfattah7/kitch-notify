import 'content_item.dart';

/// The screen the Kitch app opens when a user taps the notification.
enum TapDestination {
  home,
  recipe,
  category,
  chef,
  brand,
  favourites;

  /// The content this destination can point at; null for fixed screens.
  ContentKind? get contentKind => switch (this) {
    recipe => ContentKind.recipe,
    category => ContentKind.category,
    chef => ContentKind.chef,
    brand => ContentKind.brand,
    home || favourites => null,
  };
}

/// Where a notification leads: a fixed screen, one item, or a list.
///
/// For a content destination with neither [en] nor [ar] set, the app opens
/// that kind's list screen (all recipes, all chefs, …).
final class TapTarget {
  const TapTarget(this.destination, {this.en, this.ar});

  final TapDestination destination;
  final ContentItem? en;
  final ContentItem? ar;

  bool get opensList =>
      destination.contentKind != null && en == null && ar == null;
}
