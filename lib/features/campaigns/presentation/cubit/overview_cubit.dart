import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_state.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/campaign.dart';
import '../../domain/repositories/campaign_repositories.dart';

/// The Overview numbers and recent notifications. Refreshes in place when
/// this app creates or cancels a campaign, since the page stays alive in its
/// tab.
class OverviewCubit extends Cubit<Load<OverviewStats>> {
  OverviewCubit(this._repository) : super(const Loading()) {
    _changes = _repository.changes.listen((_) => unawaited(refresh()));
  }

  final CampaignRepository _repository;
  late final StreamSubscription<void> _changes;

  /// Bumped on every fetch so an older response can't overwrite a newer one.
  int _generation = 0;

  /// Loads (or reloads) behind a spinner.
  Future<void> load() async {
    emit(const Loading());
    // err-ignore: ERR-010 refresh() handles the Result and emits LoadFailed
    await refresh();
  }

  /// Reloads in place: the numbers on screen stay until new ones arrive,
  /// and stay if they can't be fetched.
  Future<void> refresh() async {
    final generation = ++_generation;
    final result = await _repository.overview();
    if (isClosed || generation != _generation) return;
    switch (result) {
      case Success(:final value):
        emit(Loaded(value));
      case FailureResult(:final failure):
        if (state is! Loaded<OverviewStats>) emit(LoadFailed(failure));
    }
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
