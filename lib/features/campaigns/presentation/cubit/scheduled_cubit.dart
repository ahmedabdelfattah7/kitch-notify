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

/// Notifications waiting to go out, soonest first.
class ScheduledCubit extends Cubit<ScheduledState> {
  ScheduledCubit(this._repository) : super(const ScheduledState());

  final CampaignRepository _repository;

  Future<void> load() async {
    emit(ScheduledState(noticeId: state.noticeId));
    final result = await _repository.scheduled();
    if (isClosed) return;
    emit(
      ScheduledState(
        noticeId: state.noticeId,
        items: switch (result) {
          Success(:final value) => Loaded(value),
          FailureResult(:final failure) => LoadFailed(failure),
        },
      ),
    );
  }

  Future<void> cancel(String id) async {
    if (state.cancelling.contains(id)) return;
    emit(_with(cancelling: {...state.cancelling, id}));
    final result = await _repository.cancel(id);
    if (isClosed) return;
    final cancelling = {...state.cancelling}..remove(id);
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
            cancelling: cancelling,
            cancelled: value,
            noticeId: state.noticeId + 1,
          ),
        );
      case FailureResult(:final failure):
        emit(
          ScheduledState(
            items: state.items,
            cancelling: cancelling,
            cancelFailure: failure,
            noticeId: state.noticeId + 1,
          ),
        );
    }
  }

  ScheduledState _with({required Set<String> cancelling}) => ScheduledState(
    items: state.items,
    cancelling: cancelling,
    noticeId: state.noticeId,
  );
}
