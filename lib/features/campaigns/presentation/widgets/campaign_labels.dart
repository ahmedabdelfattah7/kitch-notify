import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_message.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/util/text_direction.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../compose/domain/entities/tap_target.dart';
import '../../../compose/presentation/widgets/content_labels.dart';
import '../../domain/entities/campaign.dart';

/// Labels shared by every screen that lists notifications.
extension CampaignLabels on AppLocalizations {
  String audienceLabel(Audience audience) => switch (audience) {
    Audience.all => audienceAll,
    Audience.android => audienceAndroid,
    Audience.ios => audienceIos,
  };

  String statusLabel(CampaignStatus status) => switch (status) {
    CampaignStatus.scheduled => statusScheduled,
    CampaignStatus.sending => statusSending,
    CampaignStatus.sent => statusSent,
    CampaignStatus.failed => statusFailed,
    CampaignStatus.cancelled => statusCancelled,
  };

  /// "Recipe · Swedish Meatballs", "All chefs", "Home".
  String targetSummary(TapTarget target) {
    final kind = target.destination.contentKind;
    if (kind == null) return destinationLabel(target.destination);
    if (target.opensList) return allLabel(kind);
    final item = target.en ?? target.ar;
    return '${destinationLabel(target.destination)} · ${item?.title ?? ''}';
  }

  /// Campaign, template and team API codes; anything else is generic.
  String campaignFailure(Failure failure) => switch (failure.code) {
    'duplicate' => errorDuplicateCampaign,
    'rate_limited' => errorRateLimited,
    'push_not_configured' => errorPushNotConfigured,
    'send_at_too_soon' => sendAtTooSoon,
    'send_at_too_far' => sendAtTooFar,
    'payload_too_large' => errorPayloadTooLarge,
    'token_not_registered' => errorTokenNotRegistered,
    'push_failed' => errorPushFailed,
    'not_scheduled' => errorNotScheduled,
    'cannot_remove_self' => errorCannotRemoveSelf,
    'cannot_change_self' => errorCannotChangeSelf,
    'interrupted' => errorInterrupted,
    'bootstrap_admin' => errorBootstrapAdmin,
    'not_found' => errorNotFound,
    'invalid_request' => errorInvalidRequest,
    _ => failure.message(this),
  };
}

/// A failed campaign's stored error code, as a failure to describe.
Failure campaignErrorFailure(String? code) =>
    Failure(FailureKind.server, code: code ?? 'push_failed');

IconData destinationIconFor(TapDestination destination) =>
    destinationIcon(destination);

IconData audienceIcon(Audience audience) => switch (audience) {
  Audience.all => Icons.groups_outlined,
  Audience.android => Icons.android,
  Audience.ios => Icons.phone_iphone,
};

/// "9 Dec 2026, 6:45 PM" in the user's time zone and language.
String formatDateTime(BuildContext context, DateTime time) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  return DateFormat.yMMMd(locale).add_jm().format(time.toLocal());
}

/// A coloured pill with the campaign's status (and "Test mode" for dry runs).
class CampaignStatusChip extends StatelessWidget {
  const CampaignStatusChip({super.key, required this.campaign});

  final Campaign campaign;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = switch (campaign.status) {
      CampaignStatus.sent => AppColors.success,
      CampaignStatus.scheduled => AppColors.info,
      CampaignStatus.sending => AppColors.warningText,
      CampaignStatus.failed => AppColors.error,
      CampaignStatus.cancelled => AppColors.textMuted,
    };
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        _Pill(label: l10n.statusLabel(campaign.status), color: color),
        if (campaign.mode == PushMode.dryRun &&
            campaign.status != CampaignStatus.scheduled &&
            campaign.status != CampaignStatus.cancelled)
          _Pill(label: l10n.testModeShort, color: AppColors.textSecondary),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

/// One notification in a list: what it says, where it leads, who and when.
class CampaignTile extends StatelessWidget {
  const CampaignTile({
    super.key,
    required this.campaign,
    required this.onTap,
    this.trailing,
  });

  final Campaign campaign;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: AppColors.textMuted,
    );
    final time = campaign.isScheduled
        ? l10n.sendsAt(formatDateTime(context, campaign.when))
        : formatDateTime(context, campaign.when);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                destinationIconFor(campaign.target.destination),
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    campaign.content.title,
                    textDirection: textDirectionOf(campaign.content.title),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    campaign.content.body,
                    textDirection: textDirectionOf(campaign.content.body),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      CampaignStatusChip(campaign: campaign),
                      Text(time, style: muted),
                      Text(l10n.audienceLabel(campaign.audience), style: muted),
                      Text(
                        l10n.targetSummary(campaign.target),
                        style: muted,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        l10n.byPerson(campaign.createdBy.name),
                        style: muted,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      ),
    );
  }
}

/// A page heading with an optional subtitle and action, shared by the list
/// screens.
class PageHeading extends StatelessWidget {
  const PageHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          headingLevel: 1,
          child: Text(title, style: theme.textTheme.headlineLarge),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitle!,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
    final action = this.action;
    if (action == null) return text;
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < 600
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [text, const SizedBox(height: 16), action],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: text),
                const SizedBox(width: 16),
                action,
              ],
            ),
    );
  }
}

/// A centred message for an empty list or a failed load, with an optional
/// action (retry, create).
class ListMessage extends StatelessWidget {
  const ListMessage({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
    child: Column(
      children: [
        Icon(
          icon,
          size: 40,
          color: isError ? AppColors.error : AppColors.textMuted,
        ),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: isError ? AppColors.error : AppColors.textSecondary,
          ),
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 16),
          OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ],
    ),
  );
}

/// The standard scrolling page body: padded, left-aligned, max width.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.maxWidth = 980});

  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(32),
    child: Align(
      alignment: AlignmentDirectional.topStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}
