import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/campaign.dart';
import 'campaign_labels.dart';

/// Asks before cancelling a scheduled notification.
Future<bool> confirmCancelCampaign(
  BuildContext context,
  Campaign campaign,
) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.cancelCampaignTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(
          l10n.cancelCampaignBody(
            campaign.content.title,
            formatDateTime(context, campaign.when),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.keepScheduled),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.cancelCampaign),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
