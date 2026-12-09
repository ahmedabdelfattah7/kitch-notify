import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/member_repository.dart';
import 'session_state.dart';

export 'session_state.dart';

/// Owns the app session: follows Firebase Auth and, for each signed-in
/// account, asks the API whether it is on the team list.
///
/// The router listens to this cubit and redirects; screens never navigate
/// on sign-in or sign-out themselves.
final class SessionCubit extends Cubit<SessionState> {
  SessionCubit({required this._auth, required this._members})
    : super(const SessionUnknown()) {
    _subscription = _auth.authStateChanges().listen(
      _onAuthUser,
      // Without this an auth error would leave the loading screen up for
      // good; signed out shows the sign-in button instead.
      onError: (Object error, StackTrace stackTrace) {
        _generation++;
        addError(error, stackTrace);
        emit(const SessionSignedOut());
      },
    );
  }

  final AuthRepository _auth;
  final MemberRepository _members;
  late final StreamSubscription<AuthUser?> _subscription;

  /// Bumped on every auth change so a slow membership check for a previous
  /// account can't overwrite the current one.
  int _generation = 0;

  /// Checks the membership of the current account again.
  Future<void> retry() async {
    final user = switch (state) {
      SessionNoAccess(:final user) || SessionCheckFailed(:final user) => user,
      _ => null,
    };
    if (user != null) await _check(user, ++_generation);
  }

  /// Signs out of Firebase; the auth stream then emits [SessionSignedOut].
  Future<void> signOut() => _auth.signOut();

  void _onAuthUser(AuthUser? user) {
    final generation = ++_generation;
    if (user == null) {
      emit(const SessionSignedOut());
      return;
    }
    unawaited(_check(user, generation));
  }

  Future<void> _check(AuthUser user, int generation) async {
    emit(SessionChecking(user));
    final result = await _members.fetchCurrentMember();
    if (isClosed || generation != _generation) return;
    emit(switch (result) {
      Success(:final value) => SessionSignedIn(value),
      FailureResult(failure: Failure(code: 'not_member')) => SessionNoAccess(
        user,
      ),
      FailureResult(:final failure) => SessionCheckFailed(user, failure),
    });
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
