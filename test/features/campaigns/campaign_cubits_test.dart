import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/bloc/load_state.dart';
import 'package:kitch_notify/core/error/failure.dart';
import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/campaign.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/team_member.dart';
import 'package:kitch_notify/features/campaigns/presentation/cubit/campaign_detail_cubit.dart';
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

  group('ScheduledCubit', () {
    late FakeCampaignRepository repository;
    late ScheduledCubit cubit;

    List<String> ids() => (cubit.state.items as Loaded<List<Campaign>>).value
        .map((c) => c.id)
        .toList();

    setUp(() async {
      repository = FakeCampaignRepository()
        ..scheduledResult = Success([
          campaign(id: 'a', status: CampaignStatus.scheduled),
          campaign(id: 'b', status: CampaignStatus.scheduled),
        ]);
      cubit = ScheduledCubit(repository);
      await cubit.load();
    });
    tearDown(() => cubit.close());

    test('removes a cancelled campaign from the list', () async {
      await cubit.cancel('a');

      expect(ids(), ['b']);
      expect(cubit.state.cancelled?.id, 'a');
      expect(repository.cancelled, ['a']);
    });

    test('a failed cancel keeps the list and reports it', () async {
      repository.cancelResult = const FailureResult(
        Failure(FailureKind.network),
      );
      await cubit.cancel('a');

      expect(ids(), ['a', 'b']);
      expect(cubit.state.cancelFailure?.kind, FailureKind.network);
      expect(cubit.state.cancelled, isNull);
      expect(cubit.state.cancelling, isEmpty);
      expect(cubit.state.noticeId, 1);
    });

    test('a cancel that lost the race shows the list as it is now', () async {
      // The cron sent 'a' before the cancel reached the API.
      repository
        ..cancelResult = const FailureResult(
          Failure(FailureKind.conflict, code: 'not_scheduled'),
        )
        ..scheduledResult = Success([
          campaign(id: 'b', status: CampaignStatus.scheduled),
        ]);
      await cubit.cancel('a');

      expect(ids(), ['b']);
      expect(cubit.state.cancelFailure?.code, 'not_scheduled');
      expect(cubit.state.cancelling, isEmpty);
    });

    test('a reload keeps a cancel that is still running', () async {
      repository.cancelGate = Completer<void>();
      final cancel = cubit.cancel('a');

      await cubit.load();
      expect(cubit.state.cancelling, {'a'});

      repository.cancelGate!.complete();
      await cancel;
      expect(cubit.state.cancelling, isEmpty);
    });
  });

  group('CampaignDetailCubit', () {
    const id = '11111111-1111-4111-8111-111111111111';
    late FakeCampaignRepository repository;

    setUp(() {
      repository = FakeCampaignRepository()
        ..byIdResult = Success(campaign(status: CampaignStatus.scheduled));
    });

    test('cancel before the campaign loads does nothing', () async {
      final cubit = CampaignDetailCubit(repository, id);
      addTearDown(cubit.close);

      await cubit.cancel();
      expect(repository.cancelled, isEmpty);
    });

    test(
      'a cancel that lost the race shows the campaign as it is now',
      () async {
        final cubit = CampaignDetailCubit(repository, id);
        addTearDown(cubit.close);
        await cubit.load();

        repository
          ..cancelResult = const FailureResult(
            Failure(FailureKind.conflict, code: 'not_scheduled'),
          )
          ..byIdResult = Success(campaign());
        await cubit.cancel();

        final shown = (cubit.state.campaign as Loaded<Campaign>).value;
        expect(shown.status, CampaignStatus.sent);
        expect(cubit.state.cancelFailure?.code, 'not_scheduled');
        expect(cubit.state.cancelling, isFalse);
      },
    );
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
