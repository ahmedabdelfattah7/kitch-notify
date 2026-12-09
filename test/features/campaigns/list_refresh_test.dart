import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/bloc/load_state.dart';
import 'package:kitch_notify/core/error/failure.dart';
import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/campaign.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/notification_template.dart';
import 'package:kitch_notify/features/campaigns/presentation/cubit/history_cubit.dart';
import 'package:kitch_notify/features/campaigns/presentation/cubit/overview_cubit.dart';
import 'package:kitch_notify/features/campaigns/presentation/cubit/scheduled_cubit.dart';
import 'package:kitch_notify/features/campaigns/presentation/cubit/templates_cubit.dart';

import '../../helpers/campaign_fakes.dart';

// Each list screen stays alive in its tab and reloads in place when this app
// creates or cancels a campaign (or saves or deletes a template): what is on
// screen stays until the new data arrives, and stays if the reload fails.

const networkDown = Failure(FailureKind.network);

/// Records every state [stream] emits from now on.
List<T> recordStates<T>(Stream<T> stream) {
  final states = <T>[];
  final subscription = stream.listen(states.add);
  addTearDown(subscription.cancel);
  return states;
}

void main() {
  group('OverviewCubit', () {
    late FakeCampaignRepository repository;
    late OverviewCubit cubit;

    OverviewStats stats(int sent) =>
        OverviewStats(sentLast7Days: sent, scheduledCount: 0, recent: const []);

    int? sentShown() => switch (cubit.state) {
      Loaded(:final value) => value.sentLast7Days,
      _ => null,
    };

    setUp(() async {
      repository = FakeCampaignRepository()..overviewResult = Success(stats(3));
      cubit = OverviewCubit(repository);
      addTearDown(cubit.close);
      await cubit.load();
    });

    test('a change shows the new numbers without a spinner', () async {
      final states = recordStates(cubit.stream);
      repository.overviewResult = Success(stats(4));

      repository.notifyChanged();
      await pumpEventQueue();

      expect(sentShown(), 4);
      expect(states, everyElement(isA<Loaded<OverviewStats>>()));
    });

    test('a refresh that fails keeps the numbers on screen', () async {
      repository.overviewResult = const FailureResult(networkDown);

      repository.notifyChanged();
      await pumpEventQueue();

      expect(sentShown(), 3);
    });

    test('a closed cubit ignores later changes', () async {
      await cubit.close();

      repository.notifyChanged();
      await pumpEventQueue();

      expect(repository.overviewCalls, 1);
    });
  });

  group('ScheduledCubit', () {
    late FakeCampaignRepository repository;
    late ScheduledCubit cubit;

    Campaign scheduled(String id) =>
        campaign(id: id, status: CampaignStatus.scheduled);

    List<String>? idsShown() => switch (cubit.state.items) {
      Loaded(:final value) => [for (final c in value) c.id],
      _ => null,
    };

    setUp(() async {
      repository = FakeCampaignRepository()
        ..scheduledResult = Success([scheduled('a')]);
      cubit = ScheduledCubit(repository);
      addTearDown(cubit.close);
      await cubit.load();
    });

    test('a change shows the new list without a spinner', () async {
      final states = recordStates(cubit.stream);
      repository.scheduledResult = Success([scheduled('a'), scheduled('b')]);

      repository.notifyChanged();
      await pumpEventQueue();

      expect(idsShown(), ['a', 'b']);
      expect(
        states.map((s) => s.items),
        everyElement(isA<Loaded<List<Campaign>>>()),
      );
    });

    test('a refresh that fails keeps the list on screen', () async {
      repository.scheduledResult = const FailureResult(networkDown);

      repository.notifyChanged();
      await pumpEventQueue();

      expect(idsShown(), ['a']);
    });

    test('a closed cubit ignores later changes', () async {
      await cubit.close();

      repository.notifyChanged();
      await pumpEventQueue();

      expect(repository.scheduledCalls, 1);
    });
  });

  group('HistoryCubit', () {
    late FakeCampaignRepository repository;
    late HistoryCubit cubit;

    List<String> idsShown() => [for (final c in cubit.state.items) c.id];

    setUp(() async {
      repository = FakeCampaignRepository()
        ..pages[null] = Success(
          CampaignPage(
            items: [campaign(id: 'a')],
            nextCursor: 'c1',
          ),
        )
        ..pages['c1'] = Success(CampaignPage(items: [campaign(id: 'b')]));
      cubit = HistoryCubit(repository);
      addTearDown(cubit.close);
      await cubit.load();
    });

    test('a change shows the new first page without a spinner', () async {
      final states = recordStates(cubit.stream);
      repository.pages[null] = Success(
        CampaignPage(
          items: [
            campaign(id: 'new'),
            campaign(id: 'a'),
          ],
        ),
      );

      repository.notifyChanged();
      await pumpEventQueue();

      expect(idsShown(), ['new', 'a']);
      expect(cubit.state.hasMore, isFalse);
      expect(states.map((s) => s.loading), everyElement(isFalse));
    });

    test('a refresh that fails keeps the list on screen', () async {
      repository.pages[null] = const FailureResult(networkDown);

      repository.notifyChanged();
      await pumpEventQueue();

      expect(idsShown(), ['a']);
      expect(cubit.state.failure, isNull);
      expect(cubit.state.hasMore, isTrue);
    });

    test('a closed cubit ignores later changes', () async {
      await cubit.close();

      repository.notifyChanged();
      await pumpEventQueue();

      expect(repository.historyCalls, [null]);
    });

    test(
      'a refresh that fails during "load more" lets it be tried again',
      () async {
        repository.historyGate = Completer<void>();
        final more = cubit.loadMore();
        expect(cubit.state.loadingMore, isTrue);

        repository.pages[null] = const FailureResult(networkDown);
        repository.notifyChanged();
        repository.historyGate!.complete();
        await more;
        await pumpEventQueue();

        expect(cubit.state.loadingMore, isFalse);
        expect(idsShown(), ['a']);
        expect(cubit.state.hasMore, isTrue);

        repository.historyGate = null;
        await cubit.loadMore();
        expect(idsShown(), ['a', 'b']);
      },
    );
  });

  group('TemplatesCubit', () {
    late FakeTemplateRepository repository;
    late TemplatesCubit cubit;

    List<String>? idsShown() => switch (cubit.state.items) {
      Loaded(:final value) => [for (final t in value) t.id],
      _ => null,
    };

    setUp(() async {
      repository = FakeTemplateRepository()
        ..allResult = Success([template(id: 'a')]);
      cubit = TemplatesCubit(repository);
      addTearDown(cubit.close);
      await cubit.load();
    });

    test('a change shows the new list without a spinner', () async {
      final states = recordStates(cubit.stream);
      repository.allResult = Success([template(id: 'b'), template(id: 'a')]);

      repository.notifyChanged();
      await pumpEventQueue();

      expect(idsShown(), ['b', 'a']);
      expect(
        states.map((s) => s.items),
        everyElement(isA<Loaded<List<NotificationTemplate>>>()),
      );
    });

    test('a refresh that fails keeps the list on screen', () async {
      repository.allResult = const FailureResult(networkDown);

      repository.notifyChanged();
      await pumpEventQueue();

      expect(idsShown(), ['a']);
    });

    test('a closed cubit ignores later changes', () async {
      await cubit.close();

      repository.notifyChanged();
      await pumpEventQueue();

      expect(repository.allCalls, 1);
    });
  });
}
