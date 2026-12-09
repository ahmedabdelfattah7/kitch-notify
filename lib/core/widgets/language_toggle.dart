import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../locale/locale_cubit.dart';
import '../theme/app_colors.dart';
import 'hover_scale.dart';

/// Compact EN / ع switcher that drives the app-wide locale (and RTL).
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = context.select<LocaleCubit, bool>(
      (cubit) => cubit.state.languageCode == 'ar',
    );
    final cubit = context.read<LocaleCubit>();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      // A transparent Material above the white fill, so the chips' focus
      // and hover highlights are drawn on top of it, not hidden under it.
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _LanguageChip(
                label: 'EN',
                semanticLabel: l10n.languageEnglish,
                selected: !isArabic,
                onTap: () => cubit.setLanguage('en'),
              ),
              _LanguageChip(
                label: 'ع',
                semanticLabel: l10n.languageArabic,
                selected: isArabic,
                onTap: () => cubit.setLanguage('ar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageChip extends StatelessWidget {
  const _LanguageChip({
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // The node wraps the InkWell so screen readers can activate it and Tab,
    // Enter and Space work; only the short visual label is excluded.
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: semanticLabel,
      child: HoverScale(
        enabled: !selected,
        child: InkWell(
          onTap: selected ? null : onTap,
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            constraints: const BoxConstraints(minHeight: 32, minWidth: 44),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: selected ? AppColors.primaryStrong : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
            ),
            // Factors of 1 shrink-wrap the label instead of filling the
            // parent's height; the constraints keep a 32 x 44 tap target.
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: ExcludeSemantics(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
