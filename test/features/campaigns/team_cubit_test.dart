import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/bloc/load_state.dart';
import 'package:kitch_notify/core/error/failure.dart';
import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/team_member.dart';
import 'package:kitch_notify/features/campaigns/presentation/cubit/team_cubit.dart';
import 'package:kitch_notify/features/session/domain/entities/member.dart';

import '../../helpers/campaign_fakes.dart';

const sara = TeamMember(
  email: 'sara@gokitch.com',
  name: 'Sara Ali',
  role: MemberRole.admin,
  bootstrap: true,
);
const amr = TeamMember(
  email: 'amr@gokitch.com',
  name: 'Amr',
  role: MemberRole.sender,
  bootstrap: false,
);

void main() {
  late FakeTeamRepository repository;
  late TeamCubit cubit;

  List<TeamMember> members() => switch (cubit.state.members) {
    Loaded(:final value) => value,
    _ => fail('Expected loaded members, got ${cubit.state.members}'),
  };

  setUp(() async {
    repository = FakeTeamRepository()..allResult = const Success([amr, sara]);
    cubit = TeamCubit(repository);
    addTearDown(cubit.close);
    await cubit.load();
  });

  test('removing someone drops them and says so', () async {
    await cubit.remove(amr);

    expect(repository.removed, ['amr@gokitch.com']);
    expect(members().map((m) => m.email), ['sara@gokitch.com']);
    expect(cubit.state.notice?.kind, TeamAction.removed);
    expect(cubit.state.notice?.failure, isNull);
    expect(cubit.state.busy, isEmpty);
  });

  test('a failed remove keeps them on the list and reports why', () async {
    repository.removeResult = const FailureResult(
      Failure(FailureKind.conflict, code: 'bootstrap_admin', statusCode: 409),
    );

    await cubit.remove(sara);

    expect(members().map((m) => m.email), [
      'amr@gokitch.com',
      'sara@gokitch.com',
    ]);
    expect(cubit.state.notice?.kind, isNull);
    expect(cubit.state.notice?.failure?.code, 'bootstrap_admin');
    expect(cubit.state.busy, isEmpty);
  });

  test('changing a role updates the member and says so', () async {
    await cubit.changeRole(amr, MemberRole.admin);

    expect(repository.saved.single, (
      email: 'amr@gokitch.com',
      role: MemberRole.admin,
      name: 'Amr',
    ));
    expect(members().first.role, MemberRole.admin);
    expect(cubit.state.notice?.kind, TeamAction.roleChanged);
    expect(cubit.state.busy, isEmpty);
  });

  test('picking the role someone already has does nothing', () async {
    final before = cubit.state;

    await cubit.changeRole(amr, MemberRole.sender);

    expect(repository.saved, isEmpty);
    expect(cubit.state, same(before));
  });

  test('a failed role change keeps the old role and reports why', () async {
    repository.saveResult = const FailureResult(Failure(FailureKind.network));

    await cubit.changeRole(amr, MemberRole.admin);

    expect(repository.saved, hasLength(1));
    expect(members().first.role, MemberRole.sender);
    expect(cubit.state.notice?.kind, isNull);
    expect(cubit.state.notice?.failure?.kind, FailureKind.network);
    expect(cubit.state.busy, isEmpty);
  });
}
