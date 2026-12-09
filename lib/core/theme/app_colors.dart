import 'package:material_ui/material_ui.dart';

/// Brand colour palette shared with Kitch Cooks Admin.
abstract final class AppColors {
  static const Color primary = Color(0xFFD4520A);

  /// The brand orange darkened just enough for 4.5:1 with white (WCAG AA):
  /// fills behind white labels and orange text. [primary] stays for large
  /// decorative fills.
  static const Color primaryStrong = Color(0xFFC64D09);
  static const Color primaryDark = Color(0xFFA83E08);
  static const Color primaryLight = Color(0xFFF5E6DF);
  static const Color surface = Color(0xFFFAFAF9);
  static const Color background = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1208);
  static const Color textSecondary = Color(0xFF5C4A30);
  // At least 4.5:1 on white, the surface and the light status pills.
  static const Color textMuted = Color(0xFF75654F);
  static const Color border = Color(0xFFE8E0D6);
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFE65100);

  /// [warning] darkened for small text (4.5:1 on white and on its own 10%
  /// tint); keep [warning] for icons and borders.
  static const Color warningText = Color(0xFFB84100);
  static const Color error = Color(0xFFC62828);
  static const Color info = Color(0xFF1565C0);
}
