import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_state.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/campaign.dart';
import '../../domain/repositories/campaign_repositories.dart';

/// The Overview numbers and recent notifications.
class OverviewCubit extends Cubit<Load<OverviewStats>> {
  OverviewCubit(this._repository) : super(const Loading());

  final CampaignRepository _repository;

  Future<void> load() async {
    emit(const Loading());
    final result = await _repository.overview();
    if (isClosed) return;
    emit(switch (result) {
      Success(:final value) => Loaded(value),
      FailureResult(:final failure) => LoadFailed(failure),
    });
  }
}
