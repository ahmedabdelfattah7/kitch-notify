import 'dart:async';

import 'package:flutter/foundation.dart';

/// Turns a stream (a cubit's `stream`) into a [Listenable] for go_router's
/// `refreshListenable`, so the redirect re-runs on every session change.
final class StreamListenable extends ChangeNotifier {
  StreamListenable(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
