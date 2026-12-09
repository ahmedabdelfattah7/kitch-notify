import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../nav_destinations.dart';
import 'side_nav_item.dart';
import 'side_nav_section.dart';
import 'sidebar_brand_header.dart';
import 'sidebar_footer.dart';
import 'sidebar_palette.dart';

/// The dark navigation panel shared with Kitch Cooks Admin: brand header,
/// sections, and the signed-in member. Purely presentational; the parent
/// supplies [selectedIndex] and handles [onDestinationSelected].
class AppSidePanel extends StatelessWidget {
  const AppSidePanel({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.isAdmin,
    this.collapsed = false,
  });

  static const double width = 264;
  static const double railWidth = 76;

  /// Index in `navDestinationsInOrder` of the active destination.
  final int selectedIndex;

  /// Called with the destination's branch index.
  final ValueChanged<int> onDestinationSelected;

  /// Shows admin-only destinations.
  final bool isAdmin;

  /// Icon-only rail mode.
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    // Running index across sections, so each row maps to its branch even
    // when admin-only rows are hidden.
    var index = 0;
    final children = <Widget>[];
    for (final section in navSections) {
      final visible = <Widget>[];
      for (final destination in section.destinations) {
        final i = index++;
        if (destination.adminOnly && !isAdmin) continue;
        visible.add(
          SideNavItem(
            icon: destination.icon,
            label: destination.label(l10n),
            selected: i == selectedIndex,
            collapsed: collapsed,
            onTap: () => onDestinationSelected(i),
          ),
        );
      }
      if (visible.isEmpty) continue;
      children
        ..add(
          collapsed
              ? const SizedBox(height: 12)
              : SideNavSection(title: section.title(l10n)),
        )
        ..addAll(visible);
    }

    return Container(
      width: collapsed ? railWidth : width,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [SidebarPalette.gradientTop, SidebarPalette.gradientBottom],
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SidebarBrandHeader(collapsed: collapsed),
            const Divider(height: 1, color: SidebarPalette.divider),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: children,
                ),
              ),
            ),
            SidebarFooter(collapsed: collapsed),
          ],
        ),
      ),
    );
  }
}
