import '../error/failure.dart';

/// Something loaded from the API: in flight, there, or failed.
sealed class Load<T> {
  const Load();
}

final class Loading<T> extends Load<T> {
  const Loading();
}

final class Loaded<T> extends Load<T> {
  const Loaded(this.value);
  final T value;
}

final class LoadFailed<T> extends Load<T> {
  const LoadFailed(this.failure);
  final Failure failure;
}

/// The outcome of a user action on a list screen (cancel, delete, save),
/// shown once as a snackbar. [id] changes with every notice, so a listener
/// can tell two identical notices apart.
final class ActionNotice {
  const ActionNotice.success(this.id, this.kind) : failure = null;
  const ActionNotice.failed(this.id, Failure this.failure) : kind = null;

  final int id;

  /// What succeeded, for the success text; null on failure.
  final Enum? kind;
  final Failure? failure;
}
