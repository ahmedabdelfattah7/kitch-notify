import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';

/// One side-panel destination.
///
/// The order of `navDestinationsInOrder` is shared by the router's shell
/// branches and the side panel, so a destination's position is its branch
/// index.
final class NavDestination {
  const NavDestination({
    required this.route,
    required this.icon,
    required this.label,
    this.adminOnly = false,
  });

  /// Route path this destination navigates to (also its branch's path).
  final String route;

  final IconData icon;

  /// Resolves the localized label for the current locale.
  final String Function(AppLocalizations l10n) label;

  /// Hidden from the panel (and blocked by the router) for non-admins.
  final bool adminOnly;
}
