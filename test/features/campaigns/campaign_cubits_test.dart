import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/bloc/load_state.dart';
import 'package:kitch_notify/core/error/failure.dart';
import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/campaign.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/team_member.dart';
import 'package:kitch_notify/features/campaigns/presentation/cubit/history_cubit.dart';
import 'package:kitch_notify/features/campaigns/presentation/cubit/scheduled_cubit.dart';
import 'package:kitch_notify/features/campaigns/presentation/cubit/team_cubit.dart';
import 'package:kitch_notify/features/session/domain/entities/member.dart';

import '../../helpers/campaign_fakes.dart';

void main() {
  group('HistoryCubit', () {
    late FakeCampaignRepository repository;

    setUp(() {
      repository = FakeCampaignRepository()
        ..pages[null] = Success(
          CampaignPage(
            items: [campaign(id: 'a')],
            nextCursor: 'c1',
          ),
        )
        ..pages['c1'] = Success(CampaignPage(items: [campaign(id: 'b')]));
    });

    test('loads the first page, then appends the next', () async {
      final cubit = HistoryCubit(repository);
      addTearDown(cubit.close);

      await cubit.load();
      expect(cubit.state.items.map((c) => c.id), ['a']);
      expect(cubit.state.hasMore, isTrue);

      await cubit.loadMore();
      expect(cubit.state.items.map((c) => c.id), ['a', 'b']);
      expect(cubit.state.hasMore, isFalse);
    });

    test('a second "load more" while one is running is dropped', () async {
      final cubit = HistoryCubit(repository);
      addTearDown(cubit.close);
      await cubit.load();

      repository.historyGate = Completer<void>();
      final first = cubit.loadMore();
      final second = cubit.loadMore();
      repository.historyGate!.complete();
      await Future.wait([first, second]);

      expect(repository.historyCalls, [null, 'c1']);
      expect(cubit.state.items, hasLength(2));
    });

    test('a failed "load more" keeps what was loaded', () async {
      final cubit = HistoryCubit(repository);
      addTearDown(cubit.close);
      await cubit.load();

      repository.pages['c1'] = const FailureResult(
        Failure(FailureKind.network),
      );
      await cubit.loadMore();

      expect(cubit.state.items, hasLength(1));
      expect(cubit.state.moreFailure, isNotNull);
      expect(cubit.state.hasMore, isTrue);
    });
  });

  test('ScheduledCubit removes a cancelled campaign from the list', () async {
    final repository = FakeCampaignRepository()
      ..scheduledResult = Success([
        campaign(id: 'a', status: CampaignStatus.scheduled),
        campaign(id: 'b', status: CampaignStatus.scheduled),
      ]);
    final cubit = ScheduledCubit(repository);
    addTearDown(cubit.close);
    await cubit.load();

    await cubit.cancel('a');

    final items = (cubit.state.items as Loaded<List<Campaign>>).value;
    expect(items.map((c) => c.id), ['b']);
    expect(cubit.state.cancelled?.id, 'a');
    expect(repository.cancelled, ['a']);
  });

  test('TeamCubit adds a member in email order', () async {
    final repository = FakeTeamRepository();
    final cubit = TeamCubit(repository);
    addTearDown(cubit.close);
    await cubit.load();

    final added = await cubit.add(
      email: ' Amr@GoKitch.com ',
      role: MemberRole.sender,
    );

    expect(added, isTrue);
    expect(repository.saved.single.email, 'amr@gokitch.com');
    final members = switch (cubit.state.members) {
      Loaded(:final value) => value,
      _ => const <TeamMember>[],
    };
    expect(members.map((m) => m.email), [
      'amr@gokitch.com',
      'sara@gokitch.com',
    ]);
  });
}
