import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/network/auth_interceptor.dart';

import '../../helpers/fake_http.dart';

/// Firebase's token source: a cached [token], and [refreshed] when asked to
/// force a refresh. Records every call's `forceRefresh`.
final class FakeIdTokens {
  FakeIdTokens({this.token = 'cached', this.refreshed = 'fresh'});

  String? token;
  String? refreshed;

  /// When set, every call throws it.
  Exception? error;
  final List<bool> calls = [];

  int get forcedRefreshes => calls.where((forced) => forced).length;

  Future<String?> call({bool forceRefresh = false}) async {
    calls.add(forceRefresh);
    if (error case final error?) throw error;
    return forceRefresh ? refreshed : token;
  }
}

void main() {
  late FakeHttpAdapter adapter;
  late FakeIdTokens tokens;
  late Dio dio;

  setUp(() {
    adapter = FakeHttpAdapter();
    tokens = FakeIdTokens();
    dio = dioOver(adapter)
      ..interceptors.add(
        AuthInterceptor(idToken: tokens.call, retryDio: dioOver(adapter)),
      );
  });

  List<Object?> authHeaders() => [
    for (final request in adapter.requests) request.headers['Authorization'],
  ];

  test('sends the cached token as a bearer header', () async {
    await dio.get<Object?>('/me');

    expect(authHeaders(), ['Bearer cached']);
    expect(tokens.calls, [false]);
  });

  test('sends no header when signed out', () async {
    tokens.token = null;

    await dio.get<Object?>('/me');

    expect(adapter.requests, hasLength(1));
    expect(adapter.last.headers.containsKey('Authorization'), isFalse);
  });

  test('a 401 is retried once with a refreshed token', () async {
    adapter.answerNext(401, '{"error":"unauthorized"}');

    final response = await dio.get<Object?>('/me');

    expect(response.statusCode, 200);
    expect(tokens.forcedRefreshes, 1);
    expect(authHeaders(), ['Bearer cached', 'Bearer fresh']);
  });

  test('a second 401 is not retried again', () async {
    adapter
      ..answerNext(401, '{"error":"unauthorized"}')
      ..answerNext(401, '{"error":"unauthorized"}');

    await expectLater(
      dio.get<Object?>('/me'),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'status',
          401,
        ),
      ),
    );
    expect(adapter.requests, hasLength(2));
    expect(tokens.forcedRefreshes, 1);
  });

  test('a 403 is neither refreshed nor retried', () async {
    adapter.answerNext(403, '{"error":"not_member"}');

    await expectLater(
      dio.get<Object?>('/me'),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'status',
          403,
        ),
      ),
    );
    expect(adapter.requests, hasLength(1));
    expect(tokens.forcedRefreshes, 0);
  });

  test('a token that fails to load sends nothing', () async {
    tokens.error = Exception('network-request-failed');

    await expectLater(
      dio.get<Object?>('/me'),
      throwsA(
        isA<DioException>().having((e) => e.error, 'error', tokens.error),
      ),
    );
    expect(adapter.requests, isEmpty);
  });
}
