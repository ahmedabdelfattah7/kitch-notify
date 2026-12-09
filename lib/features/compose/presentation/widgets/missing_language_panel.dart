import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../campaigns/domain/entities/content_item.dart';
import 'content_search_panel.dart';

/// Explains a missing language version and lets the sender pick it.
class MissingLanguagePanel extends StatelessWidget {
  const MissingLanguagePanel({
    super.key,
    required this.kind,
    required this.language,
    required this.lookupFailed,
    required this.onPicked,
  });

  final ContentKind kind;
  final ContentLanguage language;
  final bool lookupFailed;
  final void Function(ContentItem item, ContentLanguage language) onPicked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final arabic = language == ContentLanguage.ar;

    // A Material, not a DecoratedBox: the results' hover and ink paint on it.
    return Material(
      color: AppColors.warning.withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: AppColors.warning.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.translate, color: AppColors.warning, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    lookupFailed
                        ? l10n.translationLookupFailed
                        : (arabic ? l10n.missingArabic : l10n.missingEnglish),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              arabic ? l10n.findInArabic : l10n.findInEnglish,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            ContentSearchPanel(
              key: ValueKey('fix-${kind.name}-${language.name}'),
              kind: kind,
              language: language,
              lockLanguage: true,
              onPicked: onPicked,
            ),
          ],
        ),
      ),
    );
  }
}
