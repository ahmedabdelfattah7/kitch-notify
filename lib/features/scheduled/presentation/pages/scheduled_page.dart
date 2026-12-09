import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/bloc/load_state.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../campaigns/domain/entities/campaign.dart';
import '../../../campaigns/domain/repositories/campaign_repositories.dart';
import '../../../campaigns/presentation/cubit/scheduled_cubit.dart';
import '../../../campaigns/presentation/widgets/campaign_labels.dart';
import '../../../campaigns/presentation/widgets/cancel_dialog.dart';

/// Notifications waiting to go out, with a way to cancel them.
class ScheduledPage extends StatelessWidget {
  const ScheduledPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        ScheduledCubit(context.read<CampaignRepository>())..load(),
    child: const ScheduledView(),
  );
}

class ScheduledView extends StatelessWidget {
  const ScheduledView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<ScheduledCubit>();

    return BlocListener<ScheduledCubit, ScheduledState>(
      listenWhen: (previous, current) => previous.noticeId != current.noticeId,
      listener: (context, state) {
        if (state.cancelled != null) {
          showSuccessSnackbar(context, l10n.campaignCancelled);
        } else if (state.cancelFailure case final failure?) {
          showErrorSnackbar(context, l10n.campaignFailure(failure));
        }
      },
      child: BlocBuilder<ScheduledCubit, ScheduledState>(
        builder: (context, state) => PageBody(
          children: [
            PageHeading(
              title: l10n.navScheduled,
              subtitle: l10n.scheduledIntro,
              action: IconButton(
                tooltip: l10n.refresh,
                onPressed: cubit.load,
                icon: const Icon(Icons.refresh),
              ),
            ),
            const SizedBox(height: 24),
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: switch (state.items) {
                Loading() => const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                ),
                LoadFailed(:final failure) => ListMessage(
                  icon: Icons.cloud_off_outlined,
                  message: l10n.campaignFailure(failure),
                  actionLabel: l10n.retry,
                  onAction: cubit.load,
                  isError: true,
                ),
                Loaded(value: []) => ListMessage(
                  icon: Icons.event_available_outlined,
                  message: l10n.scheduledEmpty,
                  actionLabel: l10n.navCompose,
                  onAction: () => context.go(Routes.compose),
                ),
                Loaded(:final value) => Column(
                  children: [
                    for (final (index, campaign) in value.indexed) ...[
                      if (index > 0) const Divider(height: 1),
                      CampaignTile(
                        key: ValueKey(campaign.id),
                        campaign: campaign,
                        onTap: () =>
                            context.go(campaignDetailPath(campaign.id)),
                        trailing: _CancelButton(
                          campaign: campaign,
                          busy: state.cancelling.contains(campaign.id),
                        ),
                      ),
                    ],
                  ],
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CancelButton extends StatelessWidget {
  const _CancelButton({required this.campaign, required this.busy});

  final Campaign campaign;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (busy) {
      return SizedBox.square(
        dimension: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          semanticsLabel: l10n.cancelCampaign,
        ),
      );
    }
    return TextButton(
      style: TextButton.styleFrom(foregroundColor: AppColors.error),
      onPressed: () async {
        final cubit = context.read<ScheduledCubit>();
        if (await confirmCancelCampaign(context, campaign)) {
          await cubit.cancel(campaign.id);
        }
      },
      child: Text(l10n.cancelCampaign),
    );
  }
}
