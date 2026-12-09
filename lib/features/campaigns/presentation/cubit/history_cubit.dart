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

class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit(this._repository) : super(const HistoryState());

  final CampaignRepository _repository;
  int _generation = 0;

  /// Loads (or reloads) the first page.
  Future<void> load() async {
    final generation = ++_generation;
    emit(const HistoryState());
    final result = await _repository.history();
    if (isClosed || generation != _generation) return;
    emit(switch (result) {
      Success(:final value) => HistoryState(
        items: value.items,
        nextCursor: value.nextCursor,
        loading: false,
      ),
      FailureResult(:final failure) => HistoryState(
        loading: false,
        failure: failure,
      ),
    });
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

  HistoryState _copy({required bool loadingMore, Failure? moreFailure}) =>
      HistoryState(
        items: state.items,
        nextCursor: state.nextCursor,
        loading: false,
        loadingMore: loadingMore,
        moreFailure: moreFailure,
      );
}
