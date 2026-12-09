import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/util/text_direction.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../campaigns/domain/entities/campaign.dart';
import '../../../campaigns/domain/entities/notification_template.dart';
import '../../../campaigns/domain/entities/tap_target.dart';
import '../../../campaigns/presentation/widgets/campaign_labels.dart';
import '../../domain/compose_validation.dart';

/// Asks before sending or scheduling, summarising what goes out.
Future<bool> confirmSend(
  BuildContext context, {
  required Audience audience,
  required TapTarget target,
  required PushContent content,
  required DateTime? sendAt,
  required bool live,
}) async {
  final l10n = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      // Long messages scroll instead of being clipped on short windows.
      scrollable: true,
      title: Text(
        sendAt == null ? l10n.confirmSendTitle : l10n.confirmScheduleTitle,
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Notice(
              color: live ? AppColors.error : AppColors.info,
              icon: live ? Icons.warning_amber_rounded : Icons.science_outlined,
              text: live ? l10n.confirmLiveWarning : l10n.confirmDryRunNote,
            ),
            const SizedBox(height: 16),
            _SummaryRow(
              label: l10n.summaryAudience,
              value: l10n.audienceLabel(audience),
            ),
            _SummaryRow(
              label: l10n.summaryOpens,
              value: l10n.targetSummary(target),
            ),
            _SummaryRow(
              label: l10n.summaryWhen,
              value: sendAt == null
                  ? l10n.timingNow
                  : formatDateTime(context, sendAt),
            ),
            const Divider(height: 24),
            Text(
              content.title,
              textDirection: textDirectionOf(content.title),
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              content.body,
              textDirection: textDirectionOf(content.body),
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(sendAt == null ? l10n.sendNow : l10n.schedule),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Where a test send goes: null when cancelled; a null token means the
/// `kitch-testing` topic.
typedef TestChoice = ({String? token});

Future<TestChoice?> askTestDestination(BuildContext context) =>
    showDialog<TestChoice>(
      context: context,
      builder: (context) => const _TestDestinationDialog(),
    );

class _TestDestinationDialog extends StatefulWidget {
  const _TestDestinationDialog();

  @override
  State<_TestDestinationDialog> createState() => _TestDestinationDialogState();
}

class _TestDestinationDialogState extends State<_TestDestinationDialog> {
  final _token = TextEditingController();
  bool _device = false;
  bool _showError = false;

  @override
  void dispose() {
    _token.dispose();
    super.dispose();
  }

  void _send() {
    if (_device && !isValidDeviceToken(_token.text)) {
      setState(() => _showError = true);
      return;
    }
    Navigator.of(context)
        .pop<TestChoice>((token: _device ? _token.text.trim() : null));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      // Long messages scroll instead of being clipped on short windows.
      scrollable: true,
      title: Text(l10n.testSendTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: RadioGroup<bool>(
          groupValue: _device,
          onChanged: (value) => setState(() => _device = value ?? false),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RadioListTile<bool>(
                value: false,
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.testToDebugBuilds),
                subtitle: Text(l10n.testToDebugBuildsHelp),
              ),
              RadioListTile<bool>(
                value: true,
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.testToDevice),
                subtitle: Text(l10n.testToDeviceHelp),
              ),
              if (_device)
                TextField(
                  controller: _token,
                  autofocus: true,
                  // A token is Latin-only: left to right in Arabic too.
                  textDirection: TextDirection.ltr,
                  autocorrect: false,
                  enableSuggestions: false,
                  maxLines: 3,
                  minLines: 1,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    labelText: l10n.deviceTokenLabel,
                    errorText: _showError ? l10n.deviceTokenInvalid : null,
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _send, child: Text(l10n.sendTest)),
      ],
    );
  }
}

/// The name to save a template under, and whether to overwrite the
/// template the form came from.
typedef TemplateChoice = ({String name, bool overwrite});

Future<TemplateChoice?> askTemplateName(
  BuildContext context, {
  NotificationTemplate? existing,
}) => showDialog<TemplateChoice>(
  context: context,
  builder: (context) => _TemplateNameDialog(existing: existing),
);

class _TemplateNameDialog extends StatefulWidget {
  const _TemplateNameDialog({required this.existing});

  final NotificationTemplate? existing;

  @override
  State<_TemplateNameDialog> createState() => _TemplateNameDialogState();
}

class _TemplateNameDialogState extends State<_TemplateNameDialog> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late bool _overwrite = widget.existing != null;
  bool _showError = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty || name.length > 80) {
      setState(() => _showError = true);
      return;
    }
    Navigator.of(context)
        .pop<TemplateChoice>((name: name, overwrite: _overwrite));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final existing = widget.existing;
    return AlertDialog(
      title: Text(l10n.saveTemplateTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              maxLength: 80,
              onSubmitted: (_) => _save(),
              decoration: InputDecoration(
                labelText: l10n.templateNameLabel,
                hintText: l10n.templateNameHint,
                errorText: _showError ? l10n.fieldRequired : null,
              ),
            ),
            if (existing != null)
              CheckboxListTile(
                value: _overwrite,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (value) =>
                    setState(() => _overwrite = value ?? false),
                title: Text(l10n.templateOverwrite(existing.name)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }
}

/// What to do after a send: see it in History, or write another.
enum SubmitResultAction { details, another, keepEditing }

Future<SubmitResultAction> showSubmitResult(
  BuildContext context,
  Campaign campaign,
) async {
  final l10n = AppLocalizations.of(context);
  final failed = campaign.status == CampaignStatus.failed;
  final (icon, color, title, message) = switch (campaign) {
    Campaign(status: CampaignStatus.failed) => (
      Icons.error_outline,
      AppColors.error,
      l10n.resultFailedTitle,
      l10n.campaignFailure(campaignErrorFailure(campaign.error)),
    ),
    Campaign(status: CampaignStatus.scheduled) => (
      Icons.event_available_outlined,
      AppColors.info,
      l10n.resultScheduledTitle,
      l10n.resultScheduledBody(formatDateTime(context, campaign.when)),
    ),
    Campaign(mode: PushMode.dryRun) => (
      Icons.science_outlined,
      AppColors.info,
      l10n.resultDryRunTitle,
      l10n.resultDryRunBody,
    ),
    _ => (
      Icons.check_circle_outline,
      AppColors.success,
      l10n.resultSentTitle,
      l10n.resultSentBody,
    ),
  };
  final action = await showDialog<SubmitResultAction>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      icon: Icon(icon, color: color, size: 40),
      title: Text(title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(message, textAlign: TextAlign.center),
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop(SubmitResultAction.details),
          child: Text(l10n.seeDetails),
        ),
        if (failed)
          FilledButton(
            onPressed: () =>
                Navigator.of(context).pop(SubmitResultAction.keepEditing),
            child: Text(l10n.backToEditing),
          )
        else
          FilledButton(
            onPressed: () =>
                Navigator.of(context).pop(SubmitResultAction.another),
            child: Text(l10n.writeAnother),
          ),
      ],
    ),
  );
  return action ?? SubmitResultAction.keepEditing;
}

class _Notice extends StatelessWidget {
  const _Notice({required this.color, required this.icon, required this.text});

  final Color color;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: color),
            ),
          ),
        ],
      ),
    ),
  );
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
