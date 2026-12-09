import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/error/failure.dart';
import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/features/session/presentation/cubit/login_cubit.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeAuthRepository auth;

  setUp(() => auth = FakeAuthRepository());
  tearDown(() => auth.dispose());

  blocTest<LoginCubit, LoginState>(
    'returns to idle after a successful sign-in',
    build: () => LoginCubit(auth),
    act: (cubit) => cubit.signInWithGoogle(),
    expect: () => [isA<LoginInProgress>(), isA<LoginIdle>()],
  );

  blocTest<LoginCubit, LoginState>(
    'treats a closed popup as no result, not an error',
    build: () {
      auth.signInResult = const FailureResult(
        Failure(FailureKind.cancelled, code: 'popup-closed-by-user'),
      );
      return LoginCubit(auth);
    },
    act: (cubit) => cubit.signInWithGoogle(),
    expect: () => [isA<LoginInProgress>(), isA<LoginIdle>()],
  );

  blocTest<LoginCubit, LoginState>(
    'reports a blocked popup',
    build: () {
      auth.signInResult = const FailureResult(
        Failure(FailureKind.popupBlocked),
      );
      return LoginCubit(auth);
    },
    act: (cubit) => cubit.signInWithGoogle(),
    expect: () => [
      isA<LoginInProgress>(),
      isA<LoginFailed>().having(
        (s) => s.failure.kind,
        'kind',
        FailureKind.popupBlocked,
      ),
    ],
  );

  blocTest<LoginCubit, LoginState>(
    'ignores a second tap while the popup is open',
    build: () => LoginCubit(auth),
    act: (cubit) =>
        Future.wait([cubit.signInWithGoogle(), cubit.signInWithGoogle()]),
    expect: () => [isA<LoginInProgress>(), isA<LoginIdle>()],
    verify: (_) => expect(auth.signInCalls, 1),
  );
}
