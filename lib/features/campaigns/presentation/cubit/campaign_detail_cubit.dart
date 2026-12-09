import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_state.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/campaign.dart';
import '../../domain/repositories/campaign_repositories.dart';

final class CampaignDetailState {
  const CampaignDetailState({
    this.campaign = const Loading(),
    this.cancelling = false,
    this.cancelFailure,
  });

  final Load<Campaign> campaign;
  final bool cancelling;

  /// The last cancel attempt failed (shown once).
  final Failure? cancelFailure;
}

/// One notification, and cancelling it while it is scheduled.
class CampaignDetailCubit extends Cubit<CampaignDetailState> {
  CampaignDetailCubit(this._repository, this.id)
    : super(const CampaignDetailState());

  final CampaignRepository _repository;
  final String id;

  Future<void> load() async {
    emit(const CampaignDetailState());
    final result = await _repository.byId(id);
    if (isClosed) return;
    emit(
      CampaignDetailState(
        campaign: switch (result) {
          Success(:final value) => Loaded(value),
          FailureResult(:final failure) => LoadFailed(failure),
        },
      ),
    );
  }

  Future<void> cancel() async {
    if (state.cancelling || state.campaign is! Loaded<Campaign>) return;
    emit(CampaignDetailState(campaign: state.campaign, cancelling: true));
    final result = await _repository.cancel(id);
    if (isClosed) return;
    switch (result) {
      case Success(:final value):
        emit(CampaignDetailState(campaign: Loaded(value)));
      case FailureResult(:final failure):
        // Sent or cancelled in the meantime: show what it is now.
        final fresh = failure.kind == FailureKind.conflict
            ? await _repository.byId(id)
            : null;
        if (isClosed) return;
        emit(
          CampaignDetailState(
            campaign: switch (fresh) {
              Success(:final value) => Loaded(value),
              _ => state.campaign,
            },
            cancelFailure: failure,
          ),
        );
    }
  }
}
