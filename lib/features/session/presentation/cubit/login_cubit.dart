import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/repositories/auth_repository.dart';

/// Status of the Google sign-in button.
sealed class LoginState {
  const LoginState();
}

final class LoginIdle extends LoginState {
  const LoginIdle();
}

final class LoginInProgress extends LoginState {
  const LoginInProgress();
}

final class LoginFailed extends LoginState {
  const LoginFailed(this.failure);
  final Failure failure;
}

/// Runs the Google popup. On success the session cubit sees the new user and
/// the router moves on, so this cubit only reports progress and errors.
final class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._auth) : super(const LoginIdle());

  final AuthRepository _auth;

  Future<void> signInWithGoogle() async {
    if (state is LoginInProgress) return;
    emit(const LoginInProgress());
    final result = await _auth.signInWithGoogle();
    if (isClosed) return;
    emit(switch (result) {
      Success() => const LoginIdle(),
      FailureResult(failure: Failure(kind: FailureKind.cancelled)) =>
        const LoginIdle(),
      FailureResult(:final failure) => LoginFailed(failure),
    });
  }
}
