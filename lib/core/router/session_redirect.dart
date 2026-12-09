import '../../features/session/presentation/cubit/session_cubit.dart';
import 'routes.dart';

/// The router guard, as a pure function of the session and the location so
/// it can be unit-tested without a widget tree.
///
/// Returns the location to go to, or null to stay. Every branch returns null
/// once the user is at its target, so redirects can't loop.
String? sessionRedirect(SessionState session, Uri location) {
  final path = location.path;
  switch (session) {
    case SessionUnknown() || SessionChecking():
      return path == Routes.loading
          ? null
          : _withReturn(Routes.loading, location);
    case SessionSignedOut():
      return path == Routes.login ? null : _withReturn(Routes.login, location);
    case SessionNoAccess() || SessionCheckFailed():
      return path == Routes.noAccess ? null : Routes.noAccess;
    case SessionSignedIn(:final member):
      if (isPublicRoute(path)) {
        return safeReturnPath(location.queryParameters['from']) ??
            Routes.overview;
      }
      if (path == Routes.team && !member.isAdmin) return Routes.overview;
      return null;
  }
}

/// [target] with `?from=` pointing back at where the user was headed, so a
/// deep link survives sign-in. Only safe in-app shell paths are carried.
String _withReturn(String target, Uri location) {
  final from = isPublicRoute(location.path)
      ? safeReturnPath(location.queryParameters['from'])
      : safeReturnPath(location.toString());
  if (from == null || from == Routes.overview) return target;
  return Uri(path: target, queryParameters: {'from': from}).toString();
}
