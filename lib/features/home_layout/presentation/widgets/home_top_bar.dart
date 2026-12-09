import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/language_toggle.dart';
import '../../../../l10n/app_localizations.dart';

/// Top chrome of the shell: menu button, the active page title, an
/// environment badge outside production, and the language toggle.
class HomeTopBar extends StatelessWidget {
  const HomeTopBar({
    super.key,
    required this.title,
    required this.leadingIcon,
    required this.onLeadingPressed,
    this.environment,
  });

  final String title;
  final IconData leadingIcon;
  final VoidCallback onLeadingPressed;

  /// Build environment to flag (`dev`, `preview`); null in production.
  final String? environment;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final environment = this.environment;

    return Container(
      height: 68,
      padding: const EdgeInsetsDirectional.only(start: 8, end: 20),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onLeadingPressed,
            icon: Icon(leadingIcon),
            color: AppColors.textSecondary,
            tooltip: l10n.menuTooltip,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (environment != null) ...[
            _EnvironmentBadge(label: l10n.environmentBadge(environment)),
            const SizedBox(width: 12),
          ],
          const LanguageToggle(),
        ],
      ),
    );
  }
}

class _EnvironmentBadge extends StatelessWidget {
  const _EnvironmentBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          label,
          style: const TextStyle(
            color: AppColors.warningText,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
