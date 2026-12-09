import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/bloc/load_state.dart';
import '../../../../core/constants/breakpoints.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/hover_scale.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../campaigns/domain/entities/campaign.dart';
import '../../../campaigns/domain/repositories/campaign_repositories.dart';
import '../../../campaigns/presentation/cubit/overview_cubit.dart';
import '../../../campaigns/presentation/widgets/campaign_labels.dart';
import '../../../session/presentation/cubit/session_cubit.dart';

/// Landing page after sign-in: a greeting, this week's numbers, the latest
/// notifications and shortcuts to the main tasks.
class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        OverviewCubit(context.read<CampaignRepository>())..load(),
    child: const OverviewView(),
  );
}

class OverviewView extends StatelessWidget {
  const OverviewView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final name = context.select<SessionCubit, String>(
      (cubit) => switch (cubit.state) {
        SessionSignedIn(:final member) => member.name.split(' ').first,
        _ => '',
      },
    );
    final stats = context.watch<OverviewCubit>().state;

    final cards = [
      _ShortcutCard(
        icon: Icons.edit_notifications_outlined,
        title: l10n.overviewComposeTitle,
        body: l10n.overviewComposeBody,
        onTap: () => context.go(Routes.compose),
      ),
      _ShortcutCard(
        icon: Icons.schedule_outlined,
        title: l10n.overviewScheduledTitle,
        body: l10n.overviewScheduledBody,
        onTap: () => context.go(Routes.scheduled),
      ),
      _ShortcutCard(
        icon: Icons.bookmarks_outlined,
        title: l10n.overviewTemplatesTitle,
        body: l10n.overviewTemplatesBody,
        onTap: () => context.go(Routes.templates),
      ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(
          // Readable on wide monitors, like the other pages' PageBody.
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeading(
                title: l10n.overviewGreeting(name),
                subtitle: l10n.overviewIntro,
                action: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: l10n.refresh,
                      onPressed: context.read<OverviewCubit>().load,
                      icon: const Icon(Icons.refresh),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () => context.go(Routes.compose),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.navCompose),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              _Grid(
                children: switch (stats) {
                  Loaded(:final value) => [
                    _StatCard(
                      icon: Icons.send_outlined,
                      label: l10n.statSentThisWeek,
                      value: '${value.sentLast7Days}',
                    ),
                    _StatCard(
                      icon: Icons.event_outlined,
                      label: l10n.statScheduled,
                      value: '${value.scheduledCount}',
                      onTap: () => context.go(Routes.scheduled),
                    ),
                    _StatCard(
                      icon: Icons.upcoming_outlined,
                      label: l10n.statNext,
                      value: switch (value.nextScheduled) {
                        final next? => formatDateTime(context, next.when),
                        null => l10n.statNothingScheduled,
                      },
                      small: true,
                      onTap: switch (value.nextScheduled) {
                        final next? => () => context.go(
                          campaignDetailPath(next.id),
                        ),
                        null => null,
                      },
                    ),
                  ],
                  _ => [
                    for (final label in [
                      l10n.statSentThisWeek,
                      l10n.statScheduled,
                      l10n.statNext,
                    ])
                      _StatCard(
                        icon: Icons.more_horiz,
                        label: label,
                        value: stats is Loading ? '…' : '—',
                      ),
                  ],
                },
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.overviewRecentTitle,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go(Routes.history),
                    child: Text(l10n.seeAll),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: switch (stats) {
                  Loading() => const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  LoadFailed(:final failure) => ListMessage(
                    icon: Icons.cloud_off_outlined,
                    message: l10n.campaignFailure(failure),
                    actionLabel: l10n.retry,
                    onAction: context.read<OverviewCubit>().load,
                    isError: true,
                  ),
                  Loaded(value: OverviewStats(recent: [])) => ListMessage(
                    icon: Icons.notifications_none,
                    message: l10n.historyEmpty,
                    actionLabel: l10n.navCompose,
                    onAction: () => context.go(Routes.compose),
                  ),
                  Loaded(value: OverviewStats(:final recent)) => Column(
                    children: [
                      for (final (index, campaign) in recent.indexed) ...[
                        if (index > 0) const Divider(height: 1),
                        CampaignTile(
                          key: ValueKey(campaign.id),
                          campaign: campaign,
                          onTap: () =>
                              context.go(campaignDetailPath(campaign.id)),
                        ),
                      ],
                    ],
                  ),
                },
              ),
              const SizedBox(height: 28),
              _Grid(children: cards),
            ],
          ),
        ),
      ),
    );
  }
}

/// One to three equal columns, by width.
class _Grid extends StatelessWidget {
  const _Grid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 20.0;
      final columns = constraints.maxWidth >= Breakpoints.desktop
          ? 3
          : constraints.maxWidth >= Breakpoints.mobile
          ? 2
          : 1;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    this.small = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool small;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: small
                          ? theme.textTheme.titleMedium
                          : theme.textTheme.headlineMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return HoverScale(
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AppColors.primary),
                ),
                const SizedBox(height: 16),
                Text(title, style: theme.textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                  body,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
