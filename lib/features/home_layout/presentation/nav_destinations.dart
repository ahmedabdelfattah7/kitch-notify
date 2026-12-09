import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import 'models/nav_destination.dart';
import 'models/nav_section.dart';

/// The side panel's sections. Flattened in order, these are the router's
/// shell branches; keep both in sync by building branches from
/// [navDestinationsInOrder].
final List<NavSection> navSections = [
  NavSection(
    title: (l10n) => l10n.navOverviewSection,
    destinations: [
      NavDestination(
        route: Routes.overview,
        icon: Icons.space_dashboard_outlined,
        label: (l10n) => l10n.navOverview,
      ),
    ],
  ),
  NavSection(
    title: (l10n) => l10n.navNotificationsSection,
    destinations: [
      NavDestination(
        route: Routes.compose,
        icon: Icons.edit_notifications_outlined,
        label: (l10n) => l10n.navCompose,
      ),
      NavDestination(
        route: Routes.scheduled,
        icon: Icons.schedule_outlined,
        label: (l10n) => l10n.navScheduled,
      ),
      NavDestination(
        route: Routes.history,
        icon: Icons.history,
        label: (l10n) => l10n.navHistory,
      ),
      NavDestination(
        route: Routes.templates,
        icon: Icons.bookmarks_outlined,
        label: (l10n) => l10n.navTemplates,
      ),
    ],
  ),
  NavSection(
    title: (l10n) => l10n.navSystemSection,
    destinations: [
      NavDestination(
        route: Routes.team,
        icon: Icons.group_outlined,
        label: (l10n) => l10n.navTeam,
        adminOnly: true,
      ),
    ],
  ),
];

/// Every destination in panel order; index == shell branch index.
final List<NavDestination> navDestinationsInOrder = [
  for (final section in navSections) ...section.destinations,
];
