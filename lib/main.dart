import 'dart:developer' as developer;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/bloc/app_bloc_observer.dart';
import 'core/config/app_config.dart';
import 'core/di/service_locator.dart';
import 'core/locale/locale_cubit.dart';
import 'core/widgets/setup_needed_app.dart';
import 'features/campaigns/domain/repositories/campaign_repositories.dart';
import 'features/compose/domain/repositories/content_repository.dart';
import 'features/session/presentation/cubit/session_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  _installErrorHandlers();
  Bloc.observer = const AppBlocObserver();

  final config = AppConfig.fromEnvironment();
  if (!config.isFirebaseConfigured) {
    runApp(SetupNeededApp(config: config));
    return;
  }

  try {
    await Firebase.initializeApp(options: config.toFirebaseOptions());
    final firebaseAuth = FirebaseAuth.instance;
    if (config.useFirebaseEmulators) {
      await firebaseAuth.useAuthEmulator('localhost', 9099);
    }

    configureDependencies(
      config: config,
      prefs: await SharedPreferences.getInstance(),
      firebaseAuth: firebaseAuth,
    );
  } on Object catch (error, stackTrace) {
    // The app's boundary: a blocked Firebase script or unavailable storage
    // gets a message, not a blank tab.
    developer.log(
      'Startup failed',
      error: kDebugMode ? error : error.runtimeType,
      stackTrace: kDebugMode ? stackTrace : null,
    );
    runApp(const StartupFailedApp());
    return;
  }

  runApp(
    KitchNotifyApp(
      router: sl<GoRouter>(),
      session: sl<SessionCubit>(),
      locale: sl<LocaleCubit>(),
      content: sl<ContentRepository>(),
      campaigns: sl<CampaignRepository>(),
      templates: sl<TemplateRepository>(),
      team: sl<TeamRepository>(),
    ),
  );
}

/// Logs uncaught errors. Debug builds print details; release builds log the
/// type only, since messages can carry user data. Wire a crash reporter here
/// before the first wide rollout.
void _installErrorHandlers() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    if (!kDebugMode) {
      developer.log('FlutterError: ${details.exception.runtimeType}');
    }
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    developer.log(
      'Uncaught error',
      error: kDebugMode ? error : error.runtimeType,
      stackTrace: kDebugMode ? stack : null,
    );
    return true;
  };
}
