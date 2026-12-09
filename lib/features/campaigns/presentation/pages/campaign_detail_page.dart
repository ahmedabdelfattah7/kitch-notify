import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/bloc/load_state.dart';
import '../../../../core/constants/breakpoints.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/util/text_direction.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../compose/presentation/widgets/notification_preview.dart';
import '../../domain/entities/campaign.dart';
import '../../domain/repositories/campaign_repositories.dart';
import '../cubit/campaign_detail_cubit.dart';
import '../widgets/campaign_labels.dart';
import '../widgets/cancel_dialog.dart';

/// One notification: what went out, to whom, when, and how it went.
class CampaignDetailPage extends StatelessWidget {
  const CampaignDetailPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        CampaignDetailCubit(context.read<CampaignRepository>(), id)..load(),
    child: const CampaignDetailView(),
  );
}

class CampaignDetailView extends StatelessWidget {
  const CampaignDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<CampaignDetailCubit, CampaignDetailState>(
      listenWhen: (previous, current) =>
          previous.cancelling && !current.cancelling,
      listener: (context, state) {
        if (state.cancelFailure case final failure?) {
          showErrorSnackbar(context, l10n.campaignFailure(failure));
        } else {
          showSuccessSnackbar(context, l10n.campaignCancelled);
        }
      },
      builder: (context, state) => PageBody(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go(Routes.history),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: Text(l10n.backToHistory),
            ),
          ),
          const SizedBox(height: 12),
          switch (state.campaign) {
            Loading() => const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            ),
            LoadFailed(:final failure) => Card(
              margin: EdgeInsets.zero,
              child: ListMessage(
                icon: failure.code == 'not_found'
                    ? Icons.search_off
                    : Icons.cloud_off_outlined,
                message: l10n.campaignFailure(failure),
                actionLabel: failure.code == 'not_found' ? null : l10n.retry,
                onAction: context.read<CampaignDetailCubit>().load,
                isError: failure.code != 'not_found',
              ),
            ),
            Loaded(value: final campaign) => _Details(
              campaign: campaign,
              cancelling: state.cancelling,
            ),
          },
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.campaign, required this.cancelling});

  final Campaign campaign;
  final bool cancelling;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final rows = <(String, String)>[
      (l10n.summaryAudience, l10n.audienceLabel(campaign.audience)),
      (l10n.summaryOpens, l10n.targetSummary(campaign.target)),
      (l10n.detailCreated, formatDateTime(context, campaign.createdAt)),
      (l10n.detailCreatedBy, campaign.createdBy.label),
      if (campaign.sendAt case final sendAt?)
        (l10n.detailScheduledFor, formatDateTime(context, sendAt)),
      if (campaign.sentAt case final sentAt?)
        (l10n.detailSentAt, formatDateTime(context, sentAt)),
      if (campaign.cancelledAt case final cancelledAt?)
        (l10n.detailCancelledAt, formatDateTime(context, cancelledAt)),
      if (campaign.cancelledBy case final person?)
        (l10n.detailCancelledBy, person.label),
      (
        l10n.detailMode,
        campaign.mode == PushMode.live ? l10n.modeLive : l10n.modeDryRun,
      ),
      if (campaign.messageId case final id?) (l10n.detailMessageId, id),
      if (campaign.messageId != null && campaign.mode == PushMode.live)
        (l10n.detailReportsLabel, campaign.reportsLabel),
    ];

    final summary = Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CampaignStatusChip(campaign: campaign),
            const SizedBox(height: 16),
            SelectableText(
              campaign.content.title,
              textDirection: textDirectionOf(campaign.content.title),
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            SelectableText(
              campaign.content.body,
              textDirection: textDirectionOf(campaign.content.body),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (campaign.status == CampaignStatus.failed) ...[
              const SizedBox(height: 16),
              Text(
                l10n.campaignFailure(campaignErrorFailure(campaign.error)),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.error,
                ),
              ),
            ],
            const Divider(height: 40),
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 160,
                      child: Text(
                        label,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    Expanded(
                      child: SelectableText(
                        value,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                OutlinedButton.icon(
                  onPressed: () => context.go(composeCopyPath(campaign.id)),
                  icon: const Icon(Icons.copy_outlined, size: 18),
                  label: Text(l10n.duplicate),
                ),
                if (campaign.isScheduled)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.error,
                    ),
                    onPressed: cancelling
                        ? null
                        : () async {
                            final cubit = context.read<CampaignDetailCubit>();
                            if (await confirmCancelCampaign(
                              context,
                              campaign,
                            )) {
                              await cubit.cancel();
                            }
                          },
                    icon: cancelling
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.event_busy_outlined, size: 18),
                    label: Text(l10n.cancelCampaign),
                  ),
              ],
            ),
          ],
        ),
      ),
    );

    final preview = NotificationPreview(
      title: campaign.content.title,
      body: campaign.content.body,
      imageUrl: campaign.content.imageUrl,
    );

    return LayoutBuilder(
      builder: (context, constraints) =>
          constraints.maxWidth >= Breakpoints.detailSidePreview
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: summary),
                const SizedBox(width: 24),
                SizedBox(width: 320, child: preview),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [summary, const SizedBox(height: 20), preview],
            ),
    );
  }
}
