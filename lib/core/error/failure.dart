/// What went wrong, independent of the transport.
enum FailureKind {
  network,
  unauthorized,
  forbidden,
  notFound,
  validation,
  conflict,
  server,
  popupBlocked,
  cancelled,
  unknown,
}

/// A domain-level error. Repositories map transport exceptions to this, so
/// logic and UI never see Dio or Firebase types. The UI turns [kind] into a
/// localized, user-safe message; [code] carries the API's machine code (for
/// example `not_member`) and is never shown verbatim.
final class Failure {
  const Failure(this.kind, {this.code, this.statusCode});

  final FailureKind kind;
  final String? code;
  final int? statusCode;

  @override
  String toString() => 'Failure($kind, code: $code, status: $statusCode)';
}
