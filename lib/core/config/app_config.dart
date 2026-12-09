import 'package:firebase_core/firebase_core.dart';

/// Build-time configuration, read from `--dart-define-from-file=config/<env>.json`.
///
/// Every value here ships inside the web bundle, so it must be public. The
/// Firebase web config is public by design; secrets live only in the API.
final class AppConfig {
  const AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.useFirebaseEmulators,
    required this.firebaseApiKey,
    required this.firebaseAuthDomain,
    required this.firebaseProjectId,
    required this.firebaseAppId,
    required this.firebaseMessagingSenderId,
  });

  /// Reads the values compiled in with `--dart-define-from-file`.
  factory AppConfig.fromEnvironment() => const AppConfig(
    environment: String.fromEnvironment('APP_ENV', defaultValue: 'dev'),
    apiBaseUrl: String.fromEnvironment('API_BASE_URL', defaultValue: '/api'),
    useFirebaseEmulators: bool.fromEnvironment('USE_FIREBASE_EMULATORS'),
    // sec-ignore: SEC-009 the Firebase web apiKey is a public identifier
    firebaseApiKey: String.fromEnvironment('FIREBASE_API_KEY'),
    firebaseAuthDomain: String.fromEnvironment('FIREBASE_AUTH_DOMAIN'),
    firebaseProjectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
    firebaseAppId: String.fromEnvironment('FIREBASE_APP_ID'),
    firebaseMessagingSenderId: String.fromEnvironment(
      'FIREBASE_MESSAGING_SENDER_ID',
    ),
  );

  /// `dev`, `preview` or `prod`.
  final String environment;

  /// Base URL of the dashboard API; same-origin `/api` on Vercel.
  final String apiBaseUrl;

  /// Talk to the local Firebase emulators (dev builds only).
  final bool useFirebaseEmulators;

  final String firebaseApiKey;
  final String firebaseAuthDomain;
  final String firebaseProjectId;
  final String firebaseAppId;
  final String firebaseMessagingSenderId;

  bool get isProduction => environment == 'prod';

  /// Whether enough Firebase values are present to start the app.
  bool get isFirebaseConfigured =>
      firebaseApiKey.isNotEmpty &&
      firebaseProjectId.isNotEmpty &&
      firebaseAppId.isNotEmpty &&
      firebaseAuthDomain.isNotEmpty;

  FirebaseOptions toFirebaseOptions() => FirebaseOptions(
    apiKey: firebaseApiKey,
    appId: firebaseAppId,
    messagingSenderId: firebaseMessagingSenderId,
    projectId: firebaseProjectId,
    authDomain: firebaseAuthDomain,
  );
}
