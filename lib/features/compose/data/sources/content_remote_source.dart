import '../../../../core/network/api_client.dart';
import '../../../campaigns/data/models/content_item_dto.dart';
import '../../../campaigns/data/models/tap_target_dto.dart';
import '../../../campaigns/domain/entities/content_item.dart';
import '../../../campaigns/domain/entities/tap_target.dart';

/// Calls the dashboard API's content and payload endpoints.
///
/// Throws `ApiException` on transport errors and [FormatException] on a
/// malformed body.
final class ContentRemoteSource {
  const ContentRemoteSource(this._client);

  final ApiClient _client;

  Future<List<ContentItem>> search(
    ContentKind kind,
    ContentLanguage language,
    String query,
  ) async => contentItemsFromJson(
    await _client.getJson(
      '/content/search',
      query: {'kind': kind.name, 'lang': language.name, 'q': query},
    ),
  );

  Future<ContentPair> pair(
    ContentKind kind,
    ContentLanguage language,
    ContentItem item,
  ) async => contentPairFromJson(
    await _client.getJson(
      '/content/pair',
      query: {
        'kind': kind.name,
        'lang': language.name,
        'id': item.id,
        if (item.taxonomy case final taxonomy?) 'taxonomy': taxonomy.slug,
      },
    ),
  );

  Future<Map<String, String>> previewData(TapTarget target) async {
    final json = await _client.postJson(
      '/payload/preview',
      body: {'target': tapTargetToJson(target)},
    );
    return switch (json) {
      {'data': final Map<String, Object?> data}
          when data.values.every((value) => value is String) =>
        data.cast<String, String>(),
      _ => throw const FormatException('Unexpected preview response'),
    };
  }
}
