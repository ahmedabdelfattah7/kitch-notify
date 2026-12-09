import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/breakpoints.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_primary_button.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/notification_preview.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../campaigns/domain/entities/campaign.dart';
import '../../../campaigns/domain/repositories/campaign_repositories.dart';
import '../../../campaigns/presentation/widgets/campaign_labels.dart';
import '../../../session/domain/entities/member.dart';
import '../../../session/presentation/cubit/session_cubit.dart';
import '../../domain/repositories/content_repository.dart';
import '../cubit/compose_cubit.dart';
import '../cubit/tap_target_cubit.dart';
import '../widgets/audience_timing_card.dart';
import '../widgets/compose_dialogs.dart';
import '../widgets/message_card.dart';
import '../widgets/tap_target_card.dart';

/// Compose a notification: where it leads, what it says, who gets it and
/// when. Opened blank, from a template (`?template=`) or as a copy of a
/// past notification (`?from=`).
class ComposePage extends StatelessWidget {
  const ComposePage({super.key, this.templateId, this.fromCampaignId});

  final String? templateId;
  final String? fromCampaignId;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (context) =>
            TapTargetCubit(context.read<ContentRepository>())..start(),
      ),
      BlocProvider(
        create: (context) {
          final cubit = ComposeCubit(
            campaigns: context.read<CampaignRepository>(),
            templates: context.read<TemplateRepository>(),
          );
          if (templateId case final String id) {
            cubit.loadTemplate(id);
          } else if (fromCampaignId case final String id) {
            cubit.loadCampaign(id);
          }
          return cubit;
        },
      ),
    ],
    child: const ComposeView(),
  );
}

/// The compose screen, given a [TapTargetCubit] and a [ComposeCubit].
class ComposeView extends StatefulWidget {
  const ComposeView({super.key, this.now = DateTime.now});

  final DateTime Function() now;

  @override
  State<ComposeView> createState() => _ComposeViewState();
}

class _ComposeViewState extends State<ComposeView> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _imageUrl = TextEditingController();

  /// Keep the form's and preview's state (search, toggles, focus) when the
  /// layout switches between side-by-side and stacked.
  final _formKey = GlobalKey(debugLabel: 'compose-form');
  final _previewKey = GlobalKey(debugLabel: 'compose-preview');

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _imageUrl.dispose();
    super.dispose();
  }

  static PushStatus _pushOf(SessionState state) => switch (state) {
    SessionSignedIn(:final member) => member.push,
    _ => const PushStatus(),
  };

  PushStatus _push(BuildContext context) =>
      _pushOf(context.read<SessionCubit>().state);

  Future<void> _send() async {
    final compose = context.read<ComposeCubit>();
    final target = context.read<TapTargetCubit>().state;
    if (!compose.checkReady(targetComplete: target.isComplete)) {
      // Otherwise a screen reader user hears nothing: the problems appear
      // elsewhere on the page and focus stays on the button.
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          _problemsText(
            AppLocalizations.of(context),
            compose.state.problems(
              targetComplete: target.isComplete,
              now: widget.now(),
            ),
          ),
          Directionality.of(context),
        ),
      );
      return;
    }
    final state = compose.state;
    final confirmed = await confirmSend(
      context,
      audience: state.audience,
      target: target.target,
      content: state.content,
      sendAt: state.timing == SendTiming.schedule ? state.sendAt : null,
      live: _push(context).live,
    );
    if (!confirmed || !mounted) return;
    await compose.submit(target.target, targetComplete: target.isComplete);
  }

  Future<void> _sendTest() async {
    final compose = context.read<ComposeCubit>();
    final target = context.read<TapTargetCubit>().state;
    final choice = await askTestDestination(context);
    if (choice == null || !mounted) return;
    await compose.sendTest(
      target.target,
      targetComplete: target.isComplete,
      deviceToken: choice.token,
    );
  }

  Future<void> _saveTemplate() async {
    final compose = context.read<ComposeCubit>();
    final target = context.read<TapTargetCubit>().state;
    final choice = await askTemplateName(
      context,
      existing: compose.state.template,
    );
    if (choice == null || !mounted) return;
    await compose.saveTemplate(
      target.target,
      name: choice.name,
      overwrite: choice.overwrite,
    );
  }

  Future<void> _onSubmitted(Campaign campaign) async {
    final compose = context.read<ComposeCubit>();
    final action = await showSubmitResult(context, campaign);
    if (!mounted) return;
    switch (action) {
      case SubmitResultAction.details:
        compose.acknowledgeSubmit();
        context.go(campaignDetailPath(campaign.id));
      case SubmitResultAction.another:
        compose.startOver();
      case SubmitResultAction.keepEditing:
        compose.acknowledgeSubmit();
    }
  }

  void _restoreFields(ComposeState state) {
    _title.text = state.title;
    _body.text = state.body;
    _imageUrl.text = state.imageUrl;
    if (state.restored case final target?) {
      context.read<TapTargetCubit>().restore(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MultiBlocListener(
      listeners: [
        BlocListener<ComposeCubit, ComposeState>(
          listenWhen: (previous, current) =>
              previous.restoreCount != current.restoreCount,
          listener: (context, state) => _restoreFields(state),
        ),
        BlocListener<ComposeCubit, ComposeState>(
          listenWhen: (previous, current) =>
              previous.submit.runtimeType != current.submit.runtimeType,
          listener: (context, state) {
            switch (state.submit) {
              case Submitted(:final campaign):
                _onSubmitted(campaign);
              case SubmitFailed(:final failure):
                showErrorSnackbar(context, l10n.campaignFailure(failure));
                context.read<ComposeCubit>().acknowledgeSubmit();
              case SubmitIdle() || Submitting():
                break;
            }
          },
        ),
        BlocListener<ComposeCubit, ComposeState>(
          listenWhen: (previous, current) =>
              previous.test.runtimeType != current.test.runtimeType,
          listener: (context, state) {
            final cubit = context.read<ComposeCubit>();
            switch (state.test) {
              case SideDone(:final value):
                showSuccessSnackbar(context, switch (value) {
                  TestSendResult(mode: PushMode.dryRun) => l10n.testSentDryRun,
                  TestSendResult(sentTo: TestDestination.device) =>
                    l10n.testSentDevice,
                  _ => l10n.testSentTopic,
                });
                cubit.clearTestResult();
              case SideFailed(:final failure):
                showErrorSnackbar(context, l10n.campaignFailure(failure));
                cubit.clearTestResult();
              case SideIdle() || SideRunning():
                break;
            }
          },
        ),
        BlocListener<ComposeCubit, ComposeState>(
          listenWhen: (previous, current) =>
              previous.templateSave.runtimeType !=
              current.templateSave.runtimeType,
          listener: (context, state) {
            final cubit = context.read<ComposeCubit>();
            switch (state.templateSave) {
              case SideDone(:final value):
                showSuccessSnackbar(context, l10n.templateSaved(value.name));
                cubit.clearTemplateSaveResult();
              case SideFailed(:final failure):
                showErrorSnackbar(context, l10n.campaignFailure(failure));
                cubit.clearTemplateSaveResult();
              case SideIdle() || SideRunning():
                break;
            }
          },
        ),
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= Breakpoints.composeSidePreview;
          final form = KeyedSubtree(
            key: _formKey,
            child: _Form(
              title: _title,
              body: _body,
              imageUrl: _imageUrl,
              now: widget.now,
              push: context.select<SessionCubit, PushStatus>(
                (cubit) => _pushOf(cubit.state),
              ),
              onSend: _send,
              onSendTest: _sendTest,
              onSaveTemplate: _saveTemplate,
            ),
          );
          final preview = KeyedSubtree(
            key: _previewKey,
            child: const _LivePreview(),
          );
          return SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Align(
              alignment: AlignmentDirectional.topStart,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 1240 : 880),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PageHeading(
                      title: l10n.navCompose,
                      subtitle: l10n.composeIntro,
                    ),
                    const SizedBox(height: 28),
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: form),
                          const SizedBox(width: 24),
                          SizedBox(width: 340, child: preview),
                        ],
                      )
                    else ...[
                      form,
                      const SizedBox(height: 20),
                      preview,
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Form extends StatelessWidget {
  const _Form({
    required this.title,
    required this.body,
    required this.imageUrl,
    required this.now,
    required this.push,
    required this.onSend,
    required this.onSendTest,
    required this.onSaveTemplate,
  });

  final TextEditingController title;
  final TextEditingController body;
  final TextEditingController imageUrl;
  final DateTime Function() now;
  final PushStatus push;
  final VoidCallback onSend;
  final VoidCallback onSendTest;
  final VoidCallback onSaveTemplate;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _PushBanner(push: push),
      const _LoadBanner(),
      const TapTargetCard(),
      const SizedBox(height: 20),
      MessageCard(title: title, body: body, imageUrl: imageUrl),
      const SizedBox(height: 20),
      AudienceTimingCard(now: now),
      const SizedBox(height: 20),
      _Problems(now: now),
      _Actions(
        canSend: push.ready,
        onSend: onSend,
        onSendTest: onSendTest,
        onSaveTemplate: onSaveTemplate,
      ),
    ],
  );
}

/// The phone preview, following the text as it's typed.
class _LivePreview extends StatelessWidget {
  const _LivePreview();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ComposeCubit>().state;
    return NotificationPreview(
      title: state.title,
      body: state.body,
      imageUrl: state.imageUrlError == null && state.imageUrl.trim().isNotEmpty
          ? state.imageUrl.trim()
          : null,
    );
  }
}

/// Says when sends don't reach phones (test mode) or can't go out at all.
class _PushBanner extends StatelessWidget {
  const _PushBanner({required this.push});

  final PushStatus push;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (push.ready && push.live) return const SizedBox.shrink();
    final (color, icon, text) = push.ready
        ? (AppColors.info, Icons.science_outlined, l10n.testModeBanner)
        : (AppColors.error, Icons.block, l10n.pushNotReadyBanner);
    return _Banner(color: color, icon: icon, text: text);
  }
}

class _LoadBanner extends StatelessWidget {
  const _LoadBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final load = context.select<ComposeCubit, LoadStatus>(
      (cubit) => cubit.state.load,
    );
    return switch (load) {
      LoadStatus.loading => const Padding(
        padding: EdgeInsets.only(bottom: 20),
        child: LinearProgressIndicator(),
      ),
      LoadStatus.failed => _Banner(
        color: AppColors.error,
        icon: Icons.error_outline,
        text: l10n.composeLoadFailed,
      ),
      LoadStatus.none || LoadStatus.loaded => const SizedBox.shrink(),
    };
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.color, required this.icon, required this.text});

  final Color color;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        border: Border.all(color: color.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// After a send attempt, lists what still needs fixing.
class _Problems extends StatelessWidget {
  const _Problems({required this.now});

  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final compose = context.watch<ComposeCubit>().state;
    final targetComplete = context.select<TapTargetCubit, bool>(
      (cubit) => cubit.state.isComplete,
    );
    if (!compose.showErrors) return const SizedBox.shrink();
    final problems = compose.problems(
      targetComplete: targetComplete,
      now: now(),
    );
    if (problems.isEmpty) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: _Banner(
        color: AppColors.error,
        icon: Icons.error_outline,
        text: _problemsText(l10n, problems),
      ),
    );
  }
}

String _problemsText(
  AppLocalizations l10n,
  Iterable<ComposeProblem> problems,
) => [
  l10n.problemsIntro,
  for (final problem in problems)
    '• ${switch (problem) {
      ComposeProblem.target => l10n.problemTarget,
      ComposeProblem.title => l10n.problemTitle,
      ComposeProblem.body => l10n.problemBody,
      ComposeProblem.imageUrl => l10n.problemImage,
      ComposeProblem.sendAt => l10n.problemSendAt,
    }}',
].join('\n');

class _Actions extends StatelessWidget {
  const _Actions({
    required this.canSend,
    required this.onSend,
    required this.onSendTest,
    required this.onSaveTemplate,
  });

  final bool canSend;
  final VoidCallback onSend;
  final VoidCallback onSendTest;
  final VoidCallback onSaveTemplate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<ComposeCubit>().state;
    final testing = state.test is SideRunning;
    final saving = state.templateSave is SideRunning;
    final schedule = state.timing == SendTiming.schedule;
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TextButton.icon(
          onPressed: saving ? null : onSaveTemplate,
          icon: const Icon(Icons.bookmark_add_outlined, size: 18),
          label: Text(
            state.template == null ? l10n.saveAsTemplate : l10n.saveTemplate,
          ),
        ),
        OutlinedButton.icon(
          onPressed: canSend && !testing ? onSendTest : null,
          icon: testing
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.science_outlined, size: 18),
          label: Text(l10n.sendTest),
        ),
        AppPrimaryButton(
          width: 220,
          label: schedule ? l10n.schedule : l10n.sendNow,
          icon: schedule ? Icons.event_available_outlined : Icons.send,
          isLoading: state.isSubmitting,
          onPressed: canSend ? onSend : null,
        ),
      ],
    );
  }
}
