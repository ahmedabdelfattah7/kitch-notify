import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../../../core/util/uuid.dart';
import '../../../campaigns/domain/entities/campaign.dart';
import '../../../campaigns/domain/entities/notification_template.dart';
import '../../../campaigns/domain/entities/tap_target.dart';
import '../../../campaigns/domain/repositories/campaign_repositories.dart';
import '../../domain/compose_validation.dart';

part 'compose_state.dart';

/// The notification's text, audience and timing, and sending it.
///
/// The destination comes from `TapTargetCubit`; the view passes its current
/// [TapTarget] into [submit], [sendTest] and [saveTemplate]. Each action
/// ignores calls while it is already running, so a double click can't send
/// twice (and the API rejects a repeated campaign id anyway).
class ComposeCubit extends Cubit<ComposeState> {
  ComposeCubit({
    required this._campaigns,
    required this._templates,
    DateTime Function()? now,
    String Function()? newId,
  }) : _now = now ?? DateTime.now,
       _newId = newId ?? newUuidV4,
       super(ComposeState(campaignId: (newId ?? newUuidV4)()));

  final CampaignRepository _campaigns;
  final TemplateRepository _templates;
  final DateTime Function() _now;
  final String Function() _newId;

  void setTitle(String value) => emit(state.copyWith(title: value));
  void setBody(String value) => emit(state.copyWith(body: value));
  void setImageUrl(String value) => emit(state.copyWith(imageUrl: value));
  void setAudience(Audience value) => emit(state.copyWith(audience: value));

  void setTiming(SendTiming value) {
    final sendAt = value == SendTiming.schedule && state.sendAt == null
        ? _defaultSendAt()
        : state.sendAt;
    emit(state.copyWith(timing: value, sendAt: sendAt));
  }

  void setSendAt(DateTime value) => emit(state.copyWith(sendAt: value));

  /// Whether everything is ready to send. Turns field errors on, so the
  /// view can show what's missing before asking for confirmation.
  bool checkReady({required bool targetComplete}) {
    final ok = state
        .problems(targetComplete: targetComplete, now: _now())
        .isEmpty;
    if (!state.showErrors) emit(state.copyWith(showErrors: true));
    return ok;
  }

  /// Sends now, or schedules. Call after [checkReady] and the user's
  /// confirmation. If the form stopped being ready in between (the send time
  /// came too close while the dialog was open), this fails with the reason
  /// rather than doing nothing.
  Future<void> submit(TapTarget target, {required bool targetComplete}) async {
    if (state.isSubmitting) return;
    if (!checkReady(targetComplete: targetComplete)) {
      emit(state.copyWith(submit: SubmitFailed(_notReady())));
      return;
    }
    emit(state.copyWith(submit: const Submitting()));
    final result = await _campaigns.create(
      CampaignDraft(
        id: state.campaignId,
        audience: state.audience,
        target: target,
        content: state.content,
        sendAt: state.timing == SendTiming.schedule ? state.sendAt : null,
      ),
    );
    if (isClosed) return;
    emit(
      state.copyWith(
        submit: switch (result) {
          Success(:final value) => Submitted(value),
          FailureResult(:final failure) => SubmitFailed(failure),
        },
      ),
    );
  }

  /// Sends the message to test phones (debug builds, or one device).
  Future<void> sendTest(
    TapTarget target, {
    required bool targetComplete,
    String? deviceToken,
  }) async {
    if (state.test is SideRunning) return;
    final textOk =
        targetComplete &&
        state.titleError == null &&
        state.bodyError == null &&
        state.imageUrlError == null;
    if (!textOk) {
      emit(state.copyWith(showErrors: true));
      return;
    }
    emit(state.copyWith(test: const SideRunning()));
    final result = await _campaigns.sendTest(
      target: target,
      content: state.content,
      deviceToken: deviceToken?.trim(),
    );
    if (isClosed) return;
    emit(
      state.copyWith(
        test: switch (result) {
          Success(:final value) => SideDone(value),
          FailureResult(:final failure) => SideFailed(failure),
        },
      ),
    );
  }

  /// Saves the form as a template: a new one, or over the template the
  /// form came from when [overwrite].
  Future<void> saveTemplate(
    TapTarget target, {
    required String name,
    bool overwrite = false,
  }) async {
    if (state.templateSave is SideRunning) return;
    final existing = overwrite ? state.template : null;
    emit(state.copyWith(templateSave: const SideRunning()));
    final draft = TemplateDraft(
      id: existing?.id ?? _newId(),
      name: name.trim(),
      audience: state.audience,
      target: target,
      content: state.content,
    );
    final result = existing == null
        ? await _templates.create(draft)
        : await _templates.update(draft);
    if (isClosed) return;
    switch (result) {
      case Success(:final value):
        emit(state.copyWith(templateSave: SideDone(value), template: value));
      case FailureResult(:final failure):
        emit(state.copyWith(templateSave: SideFailed(failure)));
    }
  }

  /// Fills the form from a saved template.
  Future<void> loadTemplate(String id) async {
    emit(state.copyWith(load: LoadStatus.loading));
    final result = await _templates.byId(id);
    if (isClosed) return;
    switch (result) {
      case Success(value: final template):
        _restore(
          audience: template.audience,
          target: template.target,
          content: template.content,
          template: template,
        );
      case FailureResult():
        emit(state.copyWith(load: LoadStatus.failed));
    }
  }

  /// Fills the form with a copy of a past campaign.
  Future<void> loadCampaign(String id) async {
    emit(state.copyWith(load: LoadStatus.loading));
    final result = await _campaigns.byId(id);
    if (isClosed) return;
    switch (result) {
      case Success(value: final campaign):
        _restore(
          audience: campaign.audience,
          target: campaign.target,
          content: campaign.content,
        );
      case FailureResult():
        emit(state.copyWith(load: LoadStatus.failed));
    }
  }

  /// A blank form with a fresh id, after a recorded send. The view clears
  /// its fields and the destination on the restore.
  void startOver() => emit(
    ComposeState(
      campaignId: _newId(),
      restored: const TapTarget(TapDestination.home),
      restoreCount: state.restoreCount + 1,
    ),
  );

  /// Dismisses a finished test send. Leaves a template save alone, which may
  /// still be running.
  void clearTestResult() => emit(state.copyWith(test: const SideIdle()));

  /// Dismisses a finished template save. Leaves a test send alone, which may
  /// still be running.
  void clearTemplateSaveResult() =>
      emit(state.copyWith(templateSave: const SideIdle()));

  /// Back to editing after a failed or finished submit. A recorded
  /// campaign gets a fresh id, so the next send is a new one.
  void acknowledgeSubmit() {
    final recorded = state.submit is Submitted;
    emit(
      state.copyWith(
        submit: const SubmitIdle(),
        campaignId: recorded ? _newId() : null,
      ),
    );
  }

  void _restore({
    required Audience audience,
    required TapTarget target,
    required PushContent content,
    NotificationTemplate? template,
  }) => emit(
    ComposeState(
      campaignId: state.campaignId,
      title: content.title,
      body: content.body,
      imageUrl: content.imageUrl ?? '',
      audience: audience,
      template: template,
      load: LoadStatus.loaded,
      restored: target,
      restoreCount: state.restoreCount + 1,
    ),
  );

  /// Why the form can't be sent, in the API's terms.
  Failure _notReady() => Failure(
    FailureKind.validation,
    code: switch (state.sendAtError(_now())) {
      SendAtError.tooSoon => 'send_at_too_soon',
      SendAtError.tooFar => 'send_at_too_far',
      _ => 'invalid_request',
    },
  );

  /// The next round quarter hour at least [scheduleMinLead] ahead.
  DateTime _defaultSendAt() {
    final earliest = _now().add(scheduleMinLead + const Duration(minutes: 1));
    final minutes = (earliest.minute / 15).ceil() * 15;
    return DateTime(
      earliest.year,
      earliest.month,
      earliest.day,
      earliest.hour,
    ).add(Duration(minutes: minutes));
  }
}
