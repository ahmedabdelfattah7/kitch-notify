/// Every route path in the app. Navigation uses these, never raw strings.
abstract final class Routes {
  static const String overview = '/';
  static const String compose = '/compose';
  static const String scheduled = '/scheduled';
  static const String history = '/history';
  static const String templates = '/templates';
  static const String team = '/team';

  static const String login = '/login';
  static const String loading = '/loading';
  static const String noAccess = '/no-access';

  /// Routes reachable without an approved session.
  static const Set<String> public = {login, loading, noAccess};

  /// Routes inside the signed-in shell (valid `?from=` targets).
  static const List<String> shell = [
    overview,
    compose,
    scheduled,
    history,
    templates,
    team,
  ];
}

bool isPublicRoute(String path) => Routes.public.contains(path);

/// One notification's details.
String campaignDetailPath(String id) =>
    '${Routes.history}/${Uri.encodeComponent(id)}';

/// The compose form filled from a template.
String composeFromTemplatePath(String id) =>
    Uri(path: Routes.compose, queryParameters: {'template': id}).toString();

/// The compose form filled with a copy of a past notification.
String composeCopyPath(String campaignId) =>
    Uri(path: Routes.compose, queryParameters: {'from': campaignId}).toString();

/// Returns [raw] when it is a safe in-app shell location to return to
/// after sign-in, otherwise null. Rejects absolute URLs, protocol-relative
/// `//host` values and unknown paths, so `?from=` can't become an open
/// redirect.
String? safeReturnPath(String? raw) {
  if (raw == null || !raw.startsWith('/') || raw.startsWith('//')) {
    return null;
  }
  final uri = Uri.tryParse(raw);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
  final path = uri.path;
  final known = Routes.shell.any(
    (route) =>
        path == route ||
        (route != Routes.overview && path.startsWith('$route/')),
  );
  return known ? uri.toString() : null;
}
