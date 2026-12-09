import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/error/failure.dart';
import 'package:kitch_notify/core/router/routes.dart';
import 'package:kitch_notify/core/router/session_redirect.dart';
import 'package:kitch_notify/features/session/presentation/cubit/session_cubit.dart';

import '../../helpers/fakes.dart';

String? redirect(SessionState s, String location) =>
    sessionRedirect(s, Uri.parse(location));

void main() {
  group('while the session is loading', () {
    test('sends shell routes to loading and remembers them', () {
      expect(
        redirect(const SessionUnknown(), '/history'),
        '/loading?from=%2Fhistory',
      );
      expect(redirect(const SessionChecking(sara), '/'), Routes.loading);
    });

    test('stays on the loading page', () {
      expect(redirect(const SessionUnknown(), '/loading?from=/history'), null);
    });
  });

  group('signed out', () {
    test('sends shell routes to login, keeping the return path', () {
      expect(
        redirect(const SessionSignedOut(), '/compose'),
        '/login?from=%2Fcompose',
      );
    });

    test('carries the return path over from the loading page', () {
      expect(
        redirect(const SessionSignedOut(), '/loading?from=%2Fhistory'),
        '/login?from=%2Fhistory',
      );
    });

    test('stays on login', () {
      expect(redirect(const SessionSignedOut(), '/login?from=/compose'), null);
    });

    test('drops unknown or external return paths', () {
      expect(redirect(const SessionSignedOut(), '/nope'), Routes.login);
      expect(
        redirect(const SessionSignedOut(), '/loading?from=//evil.com'),
        Routes.login,
      );
    });
  });

  group('signed in without access', () {
    test('goes to the no-access page and stays there', () {
      expect(redirect(const SessionNoAccess(sara), '/'), Routes.noAccess);
      expect(
        redirect(
          const SessionCheckFailed(sara, Failure(FailureKind.network)),
          '/login',
        ),
        Routes.noAccess,
      );
      expect(redirect(const SessionNoAccess(sara), '/no-access'), null);
    });
  });

  group('signed in member', () {
    test('leaves public pages for the return path or overview', () {
      expect(
        redirect(const SessionSignedIn(saraSender), '/login?from=%2Fhistory'),
        '/history',
      );
      expect(
        redirect(const SessionSignedIn(saraSender), '/loading'),
        Routes.overview,
      );
      expect(
        redirect(
          const SessionSignedIn(saraSender),
          '/login?from=https://evil.com',
        ),
        Routes.overview,
      );
    });

    test('can open shell routes', () {
      expect(redirect(const SessionSignedIn(saraSender), '/compose'), null);
    });

    test('only admins can open the team page', () {
      expect(
        redirect(const SessionSignedIn(saraSender), '/team'),
        Routes.overview,
      );
      expect(redirect(const SessionSignedIn(saraAdmin), '/team'), null);
    });
  });

  group('safeReturnPath', () {
    test('accepts known shell paths and their children', () {
      expect(safeReturnPath('/history'), '/history');
      expect(safeReturnPath('/history/abc'), '/history/abc');
      expect(safeReturnPath('/'), '/');
    });

    test('rejects everything else', () {
      for (final raw in [
        null,
        '',
        'history',
        '//evil.com',
        'https://evil.com/history',
        '/login',
        '/unknown',
        '/compose-evil',
      ]) {
        expect(safeReturnPath(raw), isNull, reason: '$raw');
      }
    });
  });
}
