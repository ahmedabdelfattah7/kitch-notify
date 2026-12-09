import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/campaigns/presentation/pages/campaign_detail_page.dart';
import '../../features/compose/presentation/pages/compose_page.dart';
import '../../features/history/presentation/pages/history_page.dart';
import '../../features/home_layout/presentation/nav_destinations.dart';
import '../../features/home_layout/presentation/pages/home_layout_page.dart';
import '../../features/overview/presentation/pages/overview_page.dart';
import '../../features/scheduled/presentation/pages/scheduled_page.dart';
import '../../features/session/presentation/cubit/session_cubit.dart';
import '../../features/session/presentation/pages/login_page.dart';
import '../../features/session/presentation/pages/no_access_page.dart';
import '../../features/session/presentation/pages/session_loading_page.dart';
import '../../features/team/presentation/pages/team_page.dart';
import '../../features/templates/presentation/pages/templates_page.dart';
import '../util/uuid.dart';
import '../widgets/not_found_page.dart';
import 'routes.dart';
import 'session_redirect.dart';
import 'stream_listenable.dart';

/// Builds the app's one router. Call once at startup (see `main.dart`).
///
/// The guard lives here: [sessionRedirect] runs on every navigation and on
/// every [SessionCubit] change, so screens never navigate on sign-in or
/// sign-out themselves.
///
/// [environmentBadge] is shown in the top bar (null in production).
GoRouter createAppRouter(SessionCubit session, {String? environmentBadge}) {
  return GoRouter(
    initialLocation: Routes.overview,
    debugLogDiagnostics: kDebugMode,
    refreshListenable: StreamListenable(session.stream),
    redirect: (context, state) => sessionRedirect(session.state, state.uri),
    errorBuilder: (context, state) => const NotFoundPage(),
    routes: [
      GoRoute(
        path: Routes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: Routes.loading,
        builder: (context, state) => const SessionLoadingPage(),
      ),
      GoRoute(
        path: Routes.noAccess,
        builder: (context, state) => const NoAccessPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => HomeLayoutPage(
          navigationShell: navigationShell,
          environment: environmentBadge,
        ),
        branches: [
          for (final destination in navDestinationsInOrder)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: destination.route,
                  builder: (context, state) =>
                      _pageFor(destination.route, state),
                  routes: [
                    if (destination.route == Routes.history)
                      GoRoute(
                        path: ':id',
                        builder: (context, state) =>
                            switch (state.pathParameters['id']) {
                              final String id when isUuidV4(id) =>
                                CampaignDetailPage(key: ValueKey(id), id: id),
                              _ => const NotFoundPage(),
                            },
                      ),
                  ],
                ),
              ],
            ),
        ],
      ),
    ],
  );
}

Widget _pageFor(String route, GoRouterState state) => switch (route) {
  Routes.overview => const OverviewPage(),
  Routes.compose => _composePage(state.uri.queryParameters),
  Routes.scheduled => const ScheduledPage(),
  Routes.history => const HistoryPage(),
  Routes.templates => const TemplatesPage(),
  Routes.team => const TeamPage(),
  _ => const NotFoundPage(),
};

/// `?template=<id>` or `?from=<campaignId>`; anything else opens a blank
/// form. Keyed by the query so opening another template starts fresh.
Widget _composePage(Map<String, String> query) {
  final template = query['template'];
  final from = query['from'];
  final templateId = isUuidV4(template) ? template : null;
  final fromId = templateId == null && isUuidV4(from) ? from : null;
  return ComposePage(
    key: ValueKey('compose:$templateId:$fromId'),
    templateId: templateId,
    fromCampaignId: fromId,
  );
}
