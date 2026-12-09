import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/campaign.dart';
import '../../domain/repositories/campaign_repositories.dart';

/// The campaign history, newest first, loaded a page at a time.
final class HistoryState {
  const HistoryState({
    this.items = const [],
    this.nextCursor,
    this.loading = true,
    this.failure,
    this.loadingMore = false,
    this.moreFailure,
  });

  final List<Campaign> items;
  final String? nextCursor;

  /// The first page is loading.
  final bool loading;

  /// The first page failed.
  final Failure? failure;
  final bool loadingMore;

  /// The last "load more" failed; the loaded items stay.
  final Failure? moreFailure;

  bool get hasMore => nextCursor != null;
}

/// Refreshes in place when this app creates or cancels a campaign, since the
/// page stays alive in its tab.
class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit(this._repository) : super(const HistoryState()) {
    _changes = _repository.changes.listen((_) => unawaited(refresh()));
  }

  final CampaignRepository _repository;
  late final StreamSubscription<void> _changes;
  int _generation = 0;

  /// Loads (or reloads) the first page behind a spinner.
  Future<void> load() async {
    emit(const HistoryState());
    await refresh();
  }

  /// Reloads the first page in place: the list on screen stays until the
  /// new page arrives, and stays if it can't be fetched.
  Future<void> refresh() async {
    final generation = ++_generation;
    final result = await _repository.history();
    if (isClosed || generation != _generation) return;
    switch (result) {
      case Success(:final value):
        emit(
          HistoryState(
            items: value.items,
            nextCursor: value.nextCursor,
            loading: false,
          ),
        );
      case FailureResult(:final failure):
        if (state.loading) {
          emit(HistoryState(loading: false, failure: failure));
        } else if (state.loadingMore) {
          // This refresh dropped a running "load more": let it be retried.
          emit(_copy(loadingMore: false));
        }
    }
  }

  /// Appends the next page. Ignored while a page is loading.
  Future<void> loadMore() async {
    final cursor = state.nextCursor;
    if (cursor == null || state.loading || state.loadingMore) return;
    final generation = _generation;
    emit(_copy(loadingMore: true));
    final result = await _repository.history(cursor: cursor);
    if (isClosed || generation != _generation) return;
    emit(switch (result) {
      Success(:final value) => HistoryState(
        items: [...state.items, ...value.items],
        nextCursor: value.nextCursor,
        loading: false,
      ),
      FailureResult(:final failure) => _copy(
        loadingMore: false,
        moreFailure: failure,
      ),
    });
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }

  HistoryState _copy({required bool loadingMore, Failure? moreFailure}) =>
      HistoryState(
        items: state.items,
        nextCursor: state.nextCursor,
        loading: false,
        loadingMore: loadingMore,
        moreFailure: moreFailure,
      );
}
