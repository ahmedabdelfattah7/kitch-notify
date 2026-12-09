import '../../../../l10n/app_localizations.dart';
import 'nav_destination.dart';

/// A titled group of [NavDestination]s in the side panel.
final class NavSection {
  const NavSection({required this.title, required this.destinations});

  final String Function(AppLocalizations l10n) title;
  final List<NavDestination> destinations;
}
