import 'package:material_ui/material_ui.dart';

import 'sidebar_palette.dart';

/// The uppercase header above a group of nav items. Hidden in rail mode.
class SideNavSection extends StatelessWidget {
  const SideNavSection({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    // Spaced capitals suit Latin; in Arabic spacing pulls the joined letters
    // apart and there is no case.
    final latin = Directionality.of(context) == TextDirection.ltr;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 20, 24, 8),
      child: Text(
        latin ? title.toUpperCase() : title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: latin ? 1.1 : 0,
          color: SidebarPalette.sectionHeader,
        ),
      ),
    );
  }
}
