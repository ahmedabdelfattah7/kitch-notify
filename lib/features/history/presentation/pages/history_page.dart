import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../campaigns/domain/repositories/campaign_repositories.dart';
import '../../../campaigns/presentation/cubit/history_cubit.dart';
import '../../../campaigns/presentation/widgets/campaign_labels.dart';

/// Every notification the team has sent or scheduled, newest first.
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        HistoryCubit(context.read<CampaignRepository>())..load(),
    child: const HistoryView(),
  );
}

class HistoryView extends StatelessWidget {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<HistoryCubit>();
    final state = context.watch<HistoryCubit>().state;

    return PageBody(
      children: [
        PageHeading(
          title: l10n.navHistory,
          subtitle: l10n.historyIntro,
          action: IconButton(
            tooltip: l10n.refresh,
            onPressed: state.loading ? null : cubit.load,
            icon: const Icon(Icons.refresh),
          ),
        ),
        const SizedBox(height: 24),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: switch (state) {
            HistoryState(loading: true) => const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            ),
            HistoryState(:final failure?) => ListMessage(
              icon: Icons.cloud_off_outlined,
              message: l10n.campaignFailure(failure),
              actionLabel: l10n.retry,
              onAction: cubit.load,
              isError: true,
            ),
            HistoryState(items: []) => ListMessage(
              icon: Icons.notifications_none,
              message: l10n.historyEmpty,
              actionLabel: l10n.navCompose,
              onAction: () => context.go(Routes.compose),
            ),
            _ => Column(
              children: [
                for (final (index, campaign) in state.items.indexed) ...[
                  if (index > 0) const Divider(height: 1),
                  CampaignTile(
                    key: ValueKey(campaign.id),
                    campaign: campaign,
                    onTap: () => context.go(campaignDetailPath(campaign.id)),
                  ),
                ],
                if (state.hasMore || state.moreFailure != null)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        if (state.moreFailure case final failure?)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(l10n.campaignFailure(failure)),
                          ),
                        OutlinedButton(
                          onPressed: state.loadingMore ? null : cubit.loadMore,
                          child: state.loadingMore
                              ? SizedBox.square(
                                  dimension: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    semanticsLabel: l10n.loadMore,
                                  ),
                                )
                              : Text(l10n.loadMore),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          },
        ),
      ],
    );
  }
}
