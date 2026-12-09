import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/error/failure.dart';
import 'package:kitch_notify/core/network/api_client.dart';
import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/features/compose/data/repositories/content_repository_impl.dart';
import 'package:kitch_notify/features/compose/data/sources/content_remote_source.dart';
import 'package:kitch_notify/features/compose/domain/entities/content_item.dart';
import 'package:kitch_notify/features/compose/domain/entities/tap_target.dart';

import '../../helpers/content_fakes.dart';

/// Answers every request with [status] and [body] and keeps the request.
final class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.status, this.body);

  final int status;
  final String body;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

(ContentRepositoryImpl, _FakeAdapter) repoAnswering(int status, String body) {
  final adapter = _FakeAdapter(status, body);
  final dio = Dio(BaseOptions(baseUrl: 'http://test/api'))
    ..httpClientAdapter = adapter;
  return (
    ContentRepositoryImpl(ContentRemoteSource(ApiClient.withDio(dio))),
    adapter,
  );
}

void main() {
  test('search sends kind, language and query', () async {
    final (repository, adapter) = repoAnswering(
      200,
      '{"items":[{"id":"27795","title":"Mexican Chicken Fattah"}]}',
    );

    final result = await repository.search(
      ContentKind.recipe,
      ContentLanguage.ar,
      'فتة',
    );

    expect((result as Success<List<ContentItem>>).value, [fattahEn]);
    expect(adapter.last!.path, '/content/search');
    expect(adapter.last!.queryParameters, {
      'kind': 'recipe',
      'lang': 'ar',
      'q': 'فتة',
    });
  });

  test('pairing a category sends its taxonomy', () async {
    final (repository, adapter) = repoAnswering(
      200,
      '{"en":{"id":"124","title":"Egyptian","taxonomy":"recipe-cuisine"},'
      '"ar":{"id":"160","title":"مصري","taxonomy":"recipe-cuisine"}}',
    );

    final result = await repository.pair(
      ContentKind.category,
      ContentLanguage.en,
      egyptianEn,
    );

    final pair = (result as Success<ContentPair>).value;
    expect(pair.ar, egyptianAr);
    expect(adapter.last!.queryParameters, {
      'kind': 'category',
      'lang': 'en',
      'id': '124',
      'taxonomy': 'recipe-cuisine',
    });
  });

  test('preview posts the target and reads the data', () async {
    final (repository, adapter) = repoAnswering(
      200,
      '{"data":{"type":"recipe","recipeId_en":"27795"}}',
    );

    final result = await repository.previewData(
      const TapTarget(TapDestination.recipe, en: fattahEn),
    );

    expect((result as Success<Map<String, String>>).value, {
      'type': 'recipe',
      'recipeId_en': '27795',
    });
    expect(adapter.last!.method, 'POST');
    expect(adapter.last!.data, {
      'target': {
        'kind': 'recipe',
        'en': {'id': '27795'},
        'ar': null,
      },
    });
  });

  test('maps 503 kitch_login_missing with its code', () async {
    final (repository, _) = repoAnswering(
      503,
      '{"error":"kitch_login_missing"}',
    );

    final result = await repository.search(
      ContentKind.chef,
      ContentLanguage.en,
      '',
    );

    expect((result as FailureResult).failure.code, 'kitch_login_missing');
  });

  test('maps a malformed body to a server failure', () async {
    final (repository, _) = repoAnswering(200, '{"data":{"type":1}}');

    final result = await repository.previewData(
      const TapTarget(TapDestination.home),
    );

    expect((result as FailureResult).failure.kind, FailureKind.server);
  });
}
