import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../../campaigns/domain/entities/content_item.dart';
import '../../../campaigns/domain/entities/tap_target.dart';
import '../../domain/repositories/content_repository.dart';

part 'tap_target_state.dart';

/// Builds where a notification leads when tapped.
///
/// Picking an item in one language looks its other-language version up and
/// fills it in, so the sender picks once. After every change the push data
/// preview is refreshed; stale lookups and previews are dropped.
class TapTargetCubit extends Cubit<TapTargetState> {
  TapTargetCubit(this._repository) : super(const TapTargetState());

  final ContentRepository _repository;
  int _pairGeneration = 0;
  int _previewGeneration = 0;

  /// Loads the preview for the initial destination.
  void start() => _update(state);

  void selectDestination(TapDestination destination) {
    if (destination == state.destination) return;
    _pairGeneration++;
    _update(TapTargetState(destination: destination));
  }

  void setOpensList(bool opensList) {
    if (opensList == state.opensList) return;
    _update(state.copyWith(opensList: opensList));
  }

  /// Sets [item] as the [language] version. The first pick also looks up
  /// the other language; later picks (fixing a missing language) don't.
  Future<void> pick(ContentItem item, ContentLanguage language) async {
    final kind = state.destination.contentKind;
    if (kind == null) return;
    final firstPick = !state.hasPick;
    final picked = language == ContentLanguage.en
        ? state.copyWith(en: item)
        : state.copyWith(ar: item);
    if (!firstPick) {
      _update(picked.copyWith(pairing: PairingStatus.done));
      return;
    }

    final generation = ++_pairGeneration;
    _update(picked.copyWith(pairing: PairingStatus.finding));
    final result = await _repository.pair(kind, language, item);
    if (isClosed || generation != _pairGeneration) return;
    switch (result) {
      case Success(value: final pair):
        final other = pair[language.other];
        _update(
          language == ContentLanguage.en
              ? state.copyWith(ar: other, pairing: PairingStatus.done)
              : state.copyWith(en: other, pairing: PairingStatus.done),
        );
      case FailureResult():
        _update(state.copyWith(pairing: PairingStatus.failed));
    }
  }

  /// Shows [target] as chosen: from a template, a past campaign, or a blank
  /// form (home).
  void restore(TapTarget target) {
    _pairGeneration++;
    final picked = target.en != null || target.ar != null;
    _update(
      TapTargetState(
        destination: target.destination,
        opensList: target.opensList,
        en: target.en,
        ar: target.ar,
        pairing: picked ? PairingStatus.done : PairingStatus.none,
      ),
    );
  }

  /// Back to searching for an item.
  void clearPick() {
    _pairGeneration++;
    _update(state.copyWith(en: null, ar: null, pairing: PairingStatus.none));
  }

  void _update(TapTargetState next) {
    emit(next.copyWith(preview: const PayloadPreviewLoading()));
    unawaited(_refreshPreview());
  }

  Future<void> _refreshPreview() async {
    final generation = ++_previewGeneration;
    final result = await _repository.previewData(state.target);
    if (isClosed || generation != _previewGeneration) return;
    emit(
      state.copyWith(
        preview: switch (result) {
          Success(:final value) => PayloadPreviewReady(value),
          FailureResult(:final failure) => PayloadPreviewFailed(failure),
        },
      ),
    );
  }
}
