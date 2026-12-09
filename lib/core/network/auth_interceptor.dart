import 'package:dio/dio.dart';

/// Supplies the current user's Firebase ID token, or null when signed out.
typedef IdTokenProvider = Future<String?> Function({bool forceRefresh});

/// Adds `Authorization: Bearer <Firebase ID token>` to every API request.
///
/// Firebase caches the token and refreshes it before it expires, so normally
/// this is a memory read. If the API still answers 401 (clock skew, revoked
/// token) the request is retried once with a force-refreshed token.
final class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({required this._idToken, required this._retryDio});

  final IdTokenProvider _idToken;

  /// Client without this interceptor, used for the single retry.
  final Dio _retryDio;

  static const _retriedKey = 'auth_retried';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final String? token;
    try {
      token = await _idToken();
    } on Exception catch (e) {
      handler.reject(DioException(requestOptions: options, error: e));
      return;
    }
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final isUnauthorized = err.response?.statusCode == 401;
    if (!isUnauthorized || options.extra[_retriedKey] == true) {
      handler.next(err);
      return;
    }
    final String? token;
    try {
      token = await _idToken(forceRefresh: true);
    } on Exception {
      handler.next(err);
      return;
    }
    if (token == null) {
      handler.next(err);
      return;
    }
    options
      ..extra[_retriedKey] = true
      ..headers['Authorization'] = 'Bearer $token';
    try {
      handler.resolve(await _retryDio.fetch<Object?>(options));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }
}
