import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../campaigns/domain/entities/content_item.dart';
import '../../../campaigns/presentation/widgets/content_labels.dart';
import '../cubit/tap_target_cubit.dart';
import 'content_thumbnail.dart';

/// The picked item, with its English and Arabic versions.
class PickedContentCard extends StatelessWidget {
  const PickedContentCard({
    super.key,
    required this.kind,
    required this.state,
    required this.onChange,
  });

  final ContentKind kind;
  final TapTargetState state;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final main = state.en ?? state.ar;
    if (main == null) return const SizedBox.shrink();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ContentThumbnail(
                  kind: kind,
                  imageUrl: state.en?.imageUrl ?? state.ar?.imageUrl,
                  size: 56,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(main.title, style: theme.textTheme.titleMedium),
                      if (main.taxonomy case final taxonomy?)
                        Text(
                          l10n.taxonomyLabel(taxonomy),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: onChange,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(l10n.changeSelection),
                ),
              ],
            ),
            const SizedBox(height: 16),
            for (final language in ContentLanguage.values) ...[
              _LanguageRow(
                language: language,
                label: l10n.languageName(language),
                item: state.pickIn(language),
                finding: state.pairing == PairingStatus.finding,
              ),
              if (language == ContentLanguage.en) const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.language,
    required this.label,
    required this.item,
    required this.finding,
  });

  final ContentLanguage language;
  final String label;
  final ContentItem? item;
  final bool finding;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: AppColors.textMuted,
    );
    final item = this.item;

    final Widget value;
    if (item != null) {
      value = Row(
        children: [
          const Icon(Icons.check_circle, color: AppColors.success, size: 18),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              item.title,
              textDirection: language == ContentLanguage.ar
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(l10n.contentId(item.id), style: muted),
        ],
      );
    } else if (finding) {
      value = Row(
        children: [
          const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 8),
          Flexible(child: Text(l10n.findingTranslation, style: muted)),
        ],
      );
    } else {
      value = Align(
        alignment: AlignmentDirectional.centerStart,
        child: Icon(
          Icons.error_outline,
          color: AppColors.warning,
          size: 18,
          semanticLabel: language == ContentLanguage.ar
              ? l10n.missingArabic
              : l10n.missingEnglish,
        ),
      );
    }

    return Row(
      children: [
        SizedBox(
          width: 88,
          child: Text(label, style: theme.textTheme.labelLarge),
        ),
        Expanded(child: value),
      ],
    );
  }
}
