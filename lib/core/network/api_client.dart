import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_exception.dart';
import 'auth_interceptor.dart';

/// The one configured HTTP client for the dashboard API (same-origin `/api`).
///
/// Remote data sources depend on this, never on Dio directly. Every call
/// returns decoded JSON or throws [ApiException].
final class ApiClient {
  ApiClient({required String baseUrl, required IdTokenProvider idToken})
    : _dio = Dio(_options(baseUrl)) {
    final retryDio = Dio(_options(baseUrl));
    _dio.interceptors.add(
      AuthInterceptor(idToken: idToken, retryDio: retryDio),
    );
    if (kDebugMode) {
      // Debug only, and never bodies or headers: they carry tokens and PII.
      _dio.interceptors.add(
        LogInterceptor(requestHeader: false, responseHeader: false),
      );
    }
  }

  /// For tests: wraps a preconfigured [Dio].
  @visibleForTesting
  ApiClient.withDio(this._dio);

  final Dio _dio;

  static BaseOptions _options(String baseUrl) => BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 15),
    sendTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    headers: const {'Accept': 'application/json'},
  );

  Future<Map<String, Object?>> getJson(
    String path, {
    Map<String, Object?>? query,
    CancelToken? cancelToken,
  }) => _send(
    () => _dio.get<Object?>(
      path,
      queryParameters: query,
      cancelToken: cancelToken,
    ),
  );

  Future<Map<String, Object?>> postJson(
    String path, {
    Object? body,
    CancelToken? cancelToken,
  }) => _send(
    () => _dio.post<Object?>(path, data: body, cancelToken: cancelToken),
  );

  Future<Map<String, Object?>> putJson(String path, {Object? body}) =>
      _send(() => _dio.put<Object?>(path, data: body));

  Future<Map<String, Object?>> delete(String path) =>
      _send(() => _dio.delete<Object?>(path));

  Future<Map<String, Object?>> _send(
    Future<Response<Object?>> Function() request,
  ) async {
    try {
      final response = await request();
      return switch (response.data) {
        final Map<String, Object?> json => json,
        null => const {},
        _ => throw const FormatException('Expected a JSON object'),
      };
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
