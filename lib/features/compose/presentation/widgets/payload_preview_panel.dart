import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failure_message.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../l10n/app_localizations.dart';
import '../cubit/tap_target_cubit.dart';

/// The custom data the app receives, for checking and Firebase-console tests.
class PayloadPreviewPanel extends StatelessWidget {
  const PayloadPreviewPanel({
    super.key,
    required this.preview,
    required this.isComplete,
  });

  final PayloadPreview preview;
  final bool isComplete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: AppColors.textMuted,
    );

    final body = !isComplete
        ? Text(l10n.payloadPickFirst, style: muted)
        : switch (preview) {
            PayloadPreviewLoading() => const LinearProgressIndicator(),
            PayloadPreviewFailed(:final failure) => Text(
              failure.message(l10n),
              style: const TextStyle(color: AppColors.error),
            ),
            PayloadPreviewReady(:final data) when data.isEmpty => Text(
              l10n.payloadEmpty,
              style: muted,
            ),
            PayloadPreviewReady(:final data) => _DataTable(data: data),
          };

    return Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsetsDirectional.only(bottom: 8),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        leading: const Icon(Icons.data_object, color: AppColors.textSecondary),
        title: Text(l10n.payloadTitle, style: theme.textTheme.titleSmall),
        subtitle: Text(l10n.payloadSubtitle, style: theme.textTheme.bodySmall),
        children: [body],
      ),
    );
  }
}

class _DataTable extends StatelessWidget {
  const _DataTable({required this.data});

  final Map<String, String> data;

  Future<void> _copy(BuildContext context) async {
    final message = AppLocalizations.of(context).dataCopied;
    await Clipboard.setData(
      ClipboardData(text: const JsonEncoder.withIndent('  ').convert(data)),
    );
    if (!context.mounted) return;
    showSuccessSnackbar(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final keyStyle = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
      color: AppColors.textSecondary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Keys and ids read left to right in both UI languages; the copy
        // button below follows the UI.
        Directionality(
          textDirection: TextDirection.ltr,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SelectionArea(
                child: Table(
                  columnWidths: const {
                    0: IntrinsicColumnWidth(),
                    1: FlexColumnWidth(),
                  },
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  children: [
                    for (final MapEntry(:key, :value) in data.entries)
                      TableRow(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(0, 6, 24, 6),
                            child: Text(key, style: keyStyle),
                          ),
                          Text(value),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            onPressed: () => _copy(context),
            icon: const Icon(Icons.copy, size: 18),
            label: Text(AppLocalizations.of(context).copyData),
          ),
        ),
      ],
    );
  }
}
