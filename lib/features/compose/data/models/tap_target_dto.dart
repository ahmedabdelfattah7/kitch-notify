import '../../domain/entities/content_item.dart';
import '../../domain/entities/tap_target.dart';

/// The `target` body the API's payload endpoints accept.
Map<String, Object?> tapTargetToJson(TapTarget target) {
  final TapTarget(:destination, :en, :ar) = target;
  return switch (destination) {
    TapDestination.home => {'kind': 'home'},
    TapDestination.favourites => {'kind': 'favourites'},
    TapDestination.chef => {'kind': 'chef', 'id': (en ?? ar)?.id},
    TapDestination.recipe || TapDestination.brand => {
      'kind': destination.name,
      'en': _ref(en),
      'ar': _ref(ar),
    },
    TapDestination.category => {
      'kind': 'category',
      'taxonomy': (en?.taxonomy ?? ar?.taxonomy)?.slug,
      'en': _ref(en, withTitle: true),
      'ar': _ref(ar, withTitle: true),
    },
  };
}

/// Categories carry their title: the app shows it on the recipes list.
Map<String, Object?>? _ref(ContentItem? item, {bool withTitle = false}) =>
    item == null
    ? null
    : {'id': item.id, if (withTitle) 'title': _clip(item.title)};

String _clip(String title) =>
    title.length <= 160 ? title : title.substring(0, 160);
