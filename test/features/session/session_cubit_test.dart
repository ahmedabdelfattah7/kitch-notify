import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/error/failure.dart';
import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/features/session/presentation/cubit/session_cubit.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeAuthRepository auth;
  late FakeMemberRepository members;

  setUp(() {
    auth = FakeAuthRepository();
    members = FakeMemberRepository();
  });
  tearDown(() => auth.dispose());

  SessionCubit build() => SessionCubit(auth: auth, members: members);

  test('starts unknown until Firebase reports a user', () {
    expect(build().state, isA<SessionUnknown>());
  });

  blocTest<SessionCubit, SessionState>(
    'signed out when Firebase has no user',
    build: build,
    act: (_) => auth.emit(null),
    expect: () => [isA<SessionSignedOut>()],
  );

  blocTest<SessionCubit, SessionState>(
    'an auth stream error signs out instead of waiting for good',
    build: build,
    act: (_) => auth.emitError(StateError('auth unavailable')),
    expect: () => [isA<SessionSignedOut>()],
    errors: () => [isA<StateError>()],
  );

  blocTest<SessionCubit, SessionState>(
    'checks a signed-in user and lets a member in',
    build: build,
    act: (_) => auth.emit(sara),
    expect: () => [
      isA<SessionChecking>(),
      isA<SessionSignedIn>().having(
        (s) => s.member.email,
        'email',
        'sara@gokitch.com',
      ),
    ],
  );

  blocTest<SessionCubit, SessionState>(
    'reports no access for an account off the team list',
    build: () {
      members.result = notMember;
      return build();
    },
    act: (_) => auth.emit(sara),
    expect: () => [
      isA<SessionChecking>(),
      isA<SessionNoAccess>().having((s) => s.user.email, 'email', sara.email),
    ],
  );

  blocTest<SessionCubit, SessionState>(
    'reports a failed check, then lets the member in on retry',
    build: () {
      members.result = offline;
      return build();
    },
    act: (cubit) async {
      auth.emit(sara);
      await Future<void>.delayed(Duration.zero);
      members.result = const Success(saraSender);
      await cubit.retry();
    },
    expect: () => [
      isA<SessionChecking>(),
      isA<SessionCheckFailed>().having(
        (s) => s.failure.kind,
        'kind',
        FailureKind.network,
      ),
      isA<SessionChecking>(),
      isA<SessionSignedIn>(),
    ],
  );

  blocTest<SessionCubit, SessionState>(
    'ignores a slow check for an account that has since signed out',
    build: () {
      members.gate = Completer<void>();
      return build();
    },
    act: (_) async {
      auth.emit(sara);
      await Future<void>.delayed(Duration.zero);
      auth.emit(null);
      await Future<void>.delayed(Duration.zero);
      members.gate!.complete();
    },
    expect: () => [isA<SessionChecking>(), isA<SessionSignedOut>()],
  );

  blocTest<SessionCubit, SessionState>(
    'signOut goes through Firebase',
    build: build,
    act: (cubit) async {
      auth.emit(sara);
      await Future<void>.delayed(Duration.zero);
      await cubit.signOut();
    },
    expect: () => [
      isA<SessionChecking>(),
      isA<SessionSignedIn>(),
      isA<SessionSignedOut>(),
    ],
    verify: (_) => expect(auth.signOutCalls, 1),
  );
}
