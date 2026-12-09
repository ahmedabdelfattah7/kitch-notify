import '../../../../core/result/result.dart';
import '../../../campaigns/domain/entities/content_item.dart';
import '../../../campaigns/domain/entities/tap_target.dart';

/// Kitch content lookups and the push data a destination becomes.
abstract interface class ContentRepository {
  /// Searches [kind] in [language]. An empty [query] lists popular items
  /// (except recipes, which need at least two letters).
  Future<Result<List<ContentItem>>> search(
    ContentKind kind,
    ContentLanguage language,
    String query,
  );

  /// [item] (in [language]) and its version in the other language.
  Future<Result<ContentPair>> pair(
    ContentKind kind,
    ContentLanguage language,
    ContentItem item,
  );

  /// The custom data the Kitch app receives for [target].
  Future<Result<Map<String, String>>> previewData(TapTarget target);
}
