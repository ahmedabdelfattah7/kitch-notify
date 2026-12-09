import 'package:material_ui/material_ui.dart';

import 'sidebar_palette.dart';

/// The uppercase header above a group of nav items. Hidden in rail mode.
class SideNavSection extends StatelessWidget {
  const SideNavSection({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 20, 24, 8),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          color: SidebarPalette.sectionHeader,
        ),
      ),
    );
  }
}
