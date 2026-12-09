import 'package:material_ui/material_ui.dart';

/// Colours of the dark side panel, shared with Kitch Cooks Admin and kept
/// local to the shell so the rest of the light-themed app is unaffected.
abstract final class SidebarPalette {
  static const Color gradientTop = Color(0xFF24180C);
  static const Color gradientBottom = Color(0xFF120B05);
  static const Color itemText = Color(0xFFCBBBA6);
  static const Color sectionHeader = Color(0xFF918069); // 4.5:1 on gradientTop
  static const Color itemHover = Color(0x14FFFFFF);
  static const Color divider = Color(0x1FFFFFFF);
}
