import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Logs bloc lifecycle in debug builds only. Logs state *types*, not state
/// contents: states can hold emails and notification text.
final class AppBlocObserver extends BlocObserver {
  const AppBlocObserver();

  static const String _logName = 'kitch_notify.bloc';

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    if (!kDebugMode) return;
    developer.log(
      '${bloc.runtimeType}: ${change.currentState.runtimeType} → '
      '${change.nextState.runtimeType}',
      name: _logName,
    );
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    if (kDebugMode) {
      developer.log(
        'Error in ${bloc.runtimeType}',
        name: _logName,
        level: 1000,
        error: error,
        stackTrace: stackTrace,
      );
    }
    super.onError(bloc, error, stackTrace);
  }
}
