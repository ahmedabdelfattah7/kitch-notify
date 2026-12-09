import 'package:dio/dio.dart';

import '../error/failure.dart';

/// Transport-level error thrown by `ApiClient`. Repositories catch it and map
/// it to a [Failure] with [toFailure]; nothing above the data layer sees it.
final class ApiException implements Exception {
  const ApiException(this.kind, {this.code, this.statusCode});

  /// Classifies a [DioException] (timeouts, offline, HTTP status codes).
  factory ApiException.fromDio(DioException e) {
    final status = e.response?.statusCode;
    final code = _errorCode(e.response?.data);
    final kind = switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout ||
      DioExceptionType.connectionError => FailureKind.network,
      DioExceptionType.cancel => FailureKind.cancelled,
      DioExceptionType.badResponse => _kindForStatus(status),
      DioExceptionType.badCertificate ||
      DioExceptionType.unknown => FailureKind.unknown,
    };
    return ApiException(kind, code: code, statusCode: status);
  }

  final FailureKind kind;
  final String? code;
  final int? statusCode;

  Failure toFailure() => Failure(kind, code: code, statusCode: statusCode);

  static FailureKind _kindForStatus(int? status) => switch (status) {
    401 => FailureKind.unauthorized,
    403 => FailureKind.forbidden,
    404 => FailureKind.notFound,
    409 => FailureKind.conflict,
    400 || 422 => FailureKind.validation,
    final int s when s >= 500 => FailureKind.server,
    _ => FailureKind.unknown,
  };

  static String? _errorCode(Object? body) => switch (body) {
    {'error': final String code} => code,
    _ => null,
  };

  @override
  String toString() => 'ApiException($kind, code: $code, status: $statusCode)';
}
