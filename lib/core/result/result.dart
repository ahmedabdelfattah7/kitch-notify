import '../error/failure.dart';

/// The outcome of an operation: a [Success] value or a [FailureResult].
///
/// Same shape as Kitch Cooks Admin, so code reads the same in both apps:
/// ```dart
/// switch (result) {
///   case Success(:final value): ...
///   case FailureResult(:final failure): ...
/// }
/// ```
sealed class Result<T> {
  const Result();
}

final class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

final class FailureResult<T> extends Result<T> {
  const FailureResult(this.failure);
  final Failure failure;
}
