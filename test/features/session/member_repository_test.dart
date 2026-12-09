import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/error/failure.dart';
import 'package:kitch_notify/core/network/api_client.dart';
import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/features/session/data/repositories/member_repository_impl.dart';
import 'package:kitch_notify/features/session/data/sources/member_remote_source.dart';
import 'package:kitch_notify/features/session/domain/entities/member.dart';

import '../../helpers/fake_http.dart';

MemberRepositoryImpl repoAnswering(int status, String body) {
  final adapter = FakeHttpAdapter(status: status, body: body);
  return MemberRepositoryImpl(
    MemberRemoteSource(ApiClient.withDio(dioOver(adapter))),
  );
}

void main() {
  test('maps /me to a member', () async {
    final result = await repoAnswering(
      200,
      '{"email":"sara@gokitch.com","name":"Sara","photoUrl":null,'
      '"role":"admin"}',
    ).fetchCurrentMember();
    final member = (result as Success<Member>).value;
    expect(member.email, 'sara@gokitch.com');
    expect(member.isAdmin, isTrue);
  });

  test('falls back to sender for an unknown role', () async {
    final result = await repoAnswering(
      200,
      '{"email":"a@b.com","name":"A","role":"owner"}',
    ).fetchCurrentMember();
    expect((result as Success<Member>).value.role, MemberRole.sender);
  });

  test('maps 403 not_member to a forbidden failure with its code', () async {
    final result = await repoAnswering(
      403,
      '{"error":"not_member"}',
    ).fetchCurrentMember();
    final failure = (result as FailureResult<Member>).failure;
    expect(failure.kind, FailureKind.forbidden);
    expect(failure.code, 'not_member');
  });

  test('maps 5xx to a server failure', () async {
    final result = await repoAnswering(
      500,
      '{"error":"internal"}',
    ).fetchCurrentMember();
    expect((result as FailureResult<Member>).failure.kind, FailureKind.server);
  });

  test('maps a malformed body to a server failure', () async {
    final result = await repoAnswering(
      200,
      '{"unexpected":true}',
    ).fetchCurrentMember();
    expect((result as FailureResult<Member>).failure.kind, FailureKind.server);
  });

  group('push status', () {
    Future<PushStatus> pushFrom(String push) async {
      final result = await repoAnswering(
        200,
        '{"email":"sara@gokitch.com","name":"Sara","role":"sender"$push}',
      ).fetchCurrentMember();
      return (result as Success<Member>).value.push;
    }

    test('live mode with a working key sends for real', () async {
      final push = await pushFrom(',"push":{"mode":"live","ready":true}');
      expect(push.live, isTrue);
      expect(push.ready, isTrue);
    });

    test('dry-run mode is ready but not live', () async {
      final push = await pushFrom(',"push":{"mode":"dry_run","ready":true}');
      expect(push.live, isFalse);
      expect(push.ready, isTrue);
    });

    test('a body without push status means sending is off', () async {
      final push = await pushFrom('');
      expect(push.ready, isFalse);
      expect(push.live, isFalse);
    });
  });
}
