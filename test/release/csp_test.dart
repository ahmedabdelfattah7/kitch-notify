// The CSP in vercel.json allows FlutterFire's inline loader scripts by hash.
// This test rebuilds those scripts from the installed firebase_core_web, so
// an upgrade that changes them fails here instead of breaking sign-in.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Firebase JS services the app loads: (window variable, script name).
const _services = [('firebase_core', 'app'), ('firebase_auth', 'auth')];

/// The two loader variants FlutterFire injects (with and without Trusted
/// Types), copied from firebase_core_web's `injectSrcScript`.
List<String> _loaderScripts(String windowVar, String url) => [
  '''
            window.ff_trigger_$windowVar = async (callback) => {
              console.debug("Initializing Firebase $windowVar");
              callback(await import("$url"));
            };
          ''',
  '''
      window.ff_trigger_$windowVar = async (callback) => {
        console.debug("Initializing Firebase $windowVar");
        callback(await import("$url"));
      };
    ''',
];

/// `supportedFirebaseJsSdkVersion` from the resolved firebase_core_web
/// package (its library is web-only, so it is read as text, not imported).
String _firebaseJsSdkVersion() {
  final config = jsonDecode(
    File('.dart_tool/package_config.json').readAsStringSync(),
  ) as Map<String, Object?>;
  final package = (config['packages']! as List<Object?>)
      .cast<Map<String, Object?>>()
      .firstWhere((p) => p['name'] == 'firebase_core_web');
  final rootUri = package['rootUri']! as String;
  final root = Directory.current.uri
      .resolve('.dart_tool/')
      .resolve(rootUri.endsWith('/') ? rootUri : '$rootUri/');
  final source = File.fromUri(root.resolve('lib/src/firebase_sdk_version.dart'))
      .readAsStringSync();
  return RegExp(r"supportedFirebaseJsSdkVersion = '([^']+)'")
      .firstMatch(source)!
      .group(1)!;
}

String _hash(String script) =>
    "'sha256-${base64.encode(sha256.convert(utf8.encode(script)).bytes)}'";

void main() {
  test('vercel.json allows the FlutterFire loader scripts by hash', () {
    final supportedFirebaseJsSdkVersion = _firebaseJsSdkVersion();
    final expected = [
      for (final (windowVar, name) in _services)
        for (final script in _loaderScripts(
          windowVar,
          'https://www.gstatic.com/firebasejs/'
          '$supportedFirebaseJsSdkVersion/firebase-$name.js',
        ))
          _hash(script),
    ];

    final vercel = jsonDecode(
      File('vercel.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final csp =
        (vercel['headers']! as List<Object?>)
                .cast<Map<String, Object?>>()
                .expand(
                  (rule) => (rule['headers']! as List<Object?>)
                      .cast<Map<String, Object?>>(),
                )
                .firstWhere(
                  (h) => h['key'] == 'Content-Security-Policy',
                )['value']!
            as String;
    final scriptSrc = csp
        .split(';')
        .map((d) => d.trim())
        .firstWhere((d) => d.startsWith('script-src '));

    final missing = expected.where((h) => !scriptSrc.contains(h)).toList();
    expect(
      missing,
      isEmpty,
      reason:
          'Firebase JS SDK $supportedFirebaseJsSdkVersion: put these in '
          'script-src in vercel.json (and drop the old ones):\n'
          '${expected.join(' ')}',
    );
  });
}
