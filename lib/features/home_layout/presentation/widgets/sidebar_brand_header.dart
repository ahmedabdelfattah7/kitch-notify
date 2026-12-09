import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import 'sidebar_palette.dart';

/// The "K  Kitch Notify / MARKETING" lockup at the top of the side panel.
class SidebarBrandHeader extends StatelessWidget {
  const SidebarBrandHeader({super.key, required this.collapsed});

  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final logo = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: const Text(
        'K',
        style: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: collapsed ? 16 : 20,
        vertical: 20,
      ),
      child: Row(
        mainAxisAlignment: collapsed
            ? MainAxisAlignment.center
            : MainAxisAlignment.start,
        children: [
          logo,
          if (!collapsed) ...[
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.appTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  // Spaced capitals for Latin only (see SideNavSection).
                  Text(
                    Directionality.of(context) == TextDirection.ltr
                        ? l10n.panelSubtitle.toUpperCase()
                        : l10n.panelSubtitle,
                    style: TextStyle(
                      color: SidebarPalette.sectionHeader,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing:
                          Directionality.of(context) == TextDirection.ltr
                          ? 1
                          : 0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
