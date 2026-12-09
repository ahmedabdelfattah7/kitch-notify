part of 'compose_cubit.dart';

/// Send now, or at a chosen time.
enum SendTiming { now, schedule }

/// Sending or scheduling the notification.
sealed class SubmitStatus {
  const SubmitStatus();
}

final class SubmitIdle extends SubmitStatus {
  const SubmitIdle();
}

final class Submitting extends SubmitStatus {
  const Submitting();
}

/// The API recorded the campaign. It may still have failed to send: check
/// its status.
final class Submitted extends SubmitStatus {
  const Submitted(this.campaign);
  final Campaign campaign;
}

final class SubmitFailed extends SubmitStatus {
  const SubmitFailed(this.failure);
  final Failure failure;
}

/// A test send, or saving a template: a side action next to the main one.
sealed class SideAction<T> {
  const SideAction();
}

final class SideIdle<T> extends SideAction<T> {
  const SideIdle();
}

final class SideRunning<T> extends SideAction<T> {
  const SideRunning();
}

final class SideDone<T> extends SideAction<T> {
  const SideDone(this.value);
  final T value;
}

final class SideFailed<T> extends SideAction<T> {
  const SideFailed(this.failure);
  final Failure failure;
}

/// Loading a template or a past campaign into the form.
enum LoadStatus { none, loading, loaded, failed }

/// Why the form can't be sent yet. The view maps each to text.
enum ComposeProblem { title, body, imageUrl, target, sendAt }

const Object _keep = Object();

/// The notification being written. Text fields are mirrored here from the
/// view's controllers; the "When tapped, open" part lives in
/// `TapTargetCubit`.
final class ComposeState {
  const ComposeState({
    required this.campaignId,
    this.title = '',
    this.body = '',
    this.imageUrl = '',
    this.audience = Audience.all,
    this.timing = SendTiming.now,
    this.sendAt,
    this.showErrors = false,
    this.submit = const SubmitIdle(),
    this.test = const SideIdle(),
    this.templateSave = const SideIdle(),
    this.template,
    this.load = LoadStatus.none,
    this.restored,
    this.restoreCount = 0,
  });

  /// The id the next send uses; renewed after each recorded campaign.
  final String campaignId;
  final String title;
  final String body;
  final String imageUrl;
  final Audience audience;
  final SendTiming timing;

  /// Local time, for [SendTiming.schedule].
  final DateTime? sendAt;

  /// Show field errors: set by the first attempt to send.
  final bool showErrors;
  final SubmitStatus submit;
  final SideAction<TestSendResult> test;
  final SideAction<NotificationTemplate> templateSave;

  /// The template this form was opened from or saved as.
  final NotificationTemplate? template;
  final LoadStatus load;

  /// Where a loaded template or campaign leads; the view hands it to
  /// `TapTargetCubit` each time [restoreCount] changes.
  final TapTarget? restored;
  final int restoreCount;

  bool get isSubmitting => submit is Submitting;

  PushContent get content => PushContent(
    title: title.trim(),
    body: body.trim(),
    imageUrl: imageUrl.trim().isEmpty ? null : imageUrl.trim(),
  );

  TextError? get titleError => validateTitle(title);
  TextError? get bodyError => validateBody(body);
  ImageUrlError? get imageUrlError => validateImageUrl(imageUrl);

  SendAtError? sendAtError(DateTime now) =>
      timing == SendTiming.now ? null : validateSendAt(sendAt, now);

  /// Everything that blocks a send, in form order.
  List<ComposeProblem> problems({
    required bool targetComplete,
    required DateTime now,
  }) => [
    if (!targetComplete) ComposeProblem.target,
    if (titleError != null) ComposeProblem.title,
    if (bodyError != null) ComposeProblem.body,
    if (imageUrlError != null) ComposeProblem.imageUrl,
    if (sendAtError(now) != null) ComposeProblem.sendAt,
  ];

  ComposeState copyWith({
    String? campaignId,
    String? title,
    String? body,
    String? imageUrl,
    Audience? audience,
    SendTiming? timing,
    Object? sendAt = _keep,
    bool? showErrors,
    SubmitStatus? submit,
    SideAction<TestSendResult>? test,
    SideAction<NotificationTemplate>? templateSave,
    Object? template = _keep,
    LoadStatus? load,
    Object? restored = _keep,
    int? restoreCount,
  }) => ComposeState(
    campaignId: campaignId ?? this.campaignId,
    title: title ?? this.title,
    body: body ?? this.body,
    imageUrl: imageUrl ?? this.imageUrl,
    audience: audience ?? this.audience,
    timing: timing ?? this.timing,
    sendAt: identical(sendAt, _keep) ? this.sendAt : sendAt as DateTime?,
    showErrors: showErrors ?? this.showErrors,
    submit: submit ?? this.submit,
    test: test ?? this.test,
    templateSave: templateSave ?? this.templateSave,
    template: identical(template, _keep)
        ? this.template
        : template as NotificationTemplate?,
    load: load ?? this.load,
    restored: identical(restored, _keep)
        ? this.restored
        : restored as TapTarget?,
    restoreCount: restoreCount ?? this.restoreCount,
  );
}
