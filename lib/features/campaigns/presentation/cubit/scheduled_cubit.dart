import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_state.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/campaign.dart';
import '../../domain/repositories/campaign_repositories.dart';

final class ScheduledState {
  const ScheduledState({
    this.items = const Loading(),
    this.cancelling = const {},
    this.cancelled,
    this.cancelFailure,
    this.noticeId = 0,
  });

  final Load<List<Campaign>> items;

  /// Ids being cancelled right now.
  final Set<String> cancelling;

  /// The last cancelled campaign, or the last failure (shown once per
  /// [noticeId]).
  final Campaign? cancelled;
  final Failure? cancelFailure;
  final int noticeId;
}

/// Notifications waiting to go out, soonest first. Refreshes in place when
/// this app creates or cancels a campaign, since the page stays alive in its
/// tab.
class ScheduledCubit extends Cubit<ScheduledState> {
  ScheduledCubit(this._repository) : super(const ScheduledState()) {
    _changes = _repository.changes.listen((_) => unawaited(refresh()));
  }

  final CampaignRepository _repository;
  late final StreamSubscription<void> _changes;

  /// Bumped on every fetch so an older response can't overwrite a newer one.
  int _generation = 0;

  /// Loads (or reloads) behind a spinner.
  Future<void> load() async {
    emit(_with(items: const Loading()));
    await refresh();
  }

  /// Reloads in place: the list on screen stays until the new one arrives,
  /// and stays if it can't be fetched.
  Future<void> refresh() async {
    final generation = ++_generation;
    final result = await _repository.scheduled();
    if (isClosed || generation != _generation) return;
    switch (result) {
      case Success(:final value):
        emit(_with(items: Loaded(value)));
      case FailureResult(:final failure):
        if (state.items is! Loaded<List<Campaign>>) {
          emit(_with(items: LoadFailed(failure)));
        }
    }
  }

  Future<void> cancel(String id) async {
    if (state.cancelling.contains(id)) return;
    emit(_with(cancelling: {...state.cancelling, id}));
    final result = await _repository.cancel(id);
    if (isClosed) return;
    switch (result) {
      case Success(:final value):
        final items = switch (state.items) {
          Loaded(:final value) => Loaded([
            for (final campaign in value)
              if (campaign.id != id) campaign,
          ]),
          final other => other,
        };
        emit(
          ScheduledState(
            items: items,
            cancelling: {...state.cancelling}..remove(id),
            cancelled: value,
            noticeId: state.noticeId + 1,
          ),
        );
      case FailureResult(:final failure):
        // Sent or cancelled in the meantime: show the list as it is now.
        final fresh = failure.kind == FailureKind.conflict
            ? await _repository.scheduled()
            : null;
        if (isClosed) return;
        emit(
          ScheduledState(
            items: switch (fresh) {
              Success(:final value) => Loaded(value),
              _ => state.items,
            },
            cancelling: {...state.cancelling}..remove(id),
            cancelFailure: failure,
            noticeId: state.noticeId + 1,
          ),
        );
    }
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }

  /// The current state with [items] or [cancelling] replaced; the last
  /// notice is not repeated.
  ScheduledState _with({
    Load<List<Campaign>>? items,
    Set<String>? cancelling,
  }) => ScheduledState(
    items: items ?? state.items,
    cancelling: cancelling ?? state.cancelling,
    noticeId: state.noticeId,
  );
}
