import 'dart:async';

import 'package:kitch_notify/core/error/failure.dart';
import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/features/session/domain/entities/auth_user.dart';
import 'package:kitch_notify/features/session/domain/entities/member.dart';
import 'package:kitch_notify/features/session/domain/repositories/auth_repository.dart';
import 'package:kitch_notify/features/session/domain/repositories/member_repository.dart';

const sara = AuthUser(
  uid: 'u1',
  email: 'sara@gokitch.com',
  displayName: 'Sara',
);
const omar = AuthUser(uid: 'u2', email: 'omar@gokitch.com');

const saraSender = Member(
  email: 'sara@gokitch.com',
  name: 'Sara Ali',
  role: MemberRole.sender,
);
const saraAdmin = Member(
  email: 'sara@gokitch.com',
  name: 'Sara Ali',
  role: MemberRole.admin,
);

final class FakeAuthRepository implements AuthRepository {
  final _users = StreamController<AuthUser?>.broadcast();
  Result<void> signInResult = const Success(null);
  int signInCalls = 0;
  int signOutCalls = 0;

  void emit(AuthUser? user) => _users.add(user);

  /// Makes the auth stream report an error, as Firebase can.
  void emitError(Object error) => _users.addError(error);

  @override
  Stream<AuthUser?> authStateChanges() => _users.stream;

  @override
  Future<Result<void>> signInWithGoogle() async {
    signInCalls++;
    return signInResult;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _users.add(null);
  }

  @override
  Future<String?> idToken({bool forceRefresh = false}) async => 'token';

  Future<void> dispose() => _users.close();
}

final class FakeMemberRepository implements MemberRepository {
  FakeMemberRepository([this.result = const Success(saraSender)]);

  Result<Member> result;

  /// When set, calls wait for it (to test overlapping checks).
  Completer<void>? gate;
  int calls = 0;

  @override
  Future<Result<Member>> fetchCurrentMember() async {
    calls++;
    final pending = result;
    await gate?.future;
    return pending;
  }
}

const notMember = FailureResult<Member>(
  Failure(FailureKind.forbidden, code: 'not_member', statusCode: 403),
);
const offline = FailureResult<Member>(Failure(FailureKind.network));
