import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';

/// [AuthRepository] backed by Firebase Auth's Google popup (web).
final class FirebaseAuthRepository implements AuthRepository {
  const FirebaseAuthRepository(this._auth);

  final FirebaseAuth _auth;

  @override
  Stream<AuthUser?> authStateChanges() =>
      _auth.authStateChanges().map(_toAuthUser);

  @override
  Future<Result<void>> signInWithGoogle() async {
    final provider = GoogleAuthProvider()
      ..setCustomParameters(const {'prompt': 'select_account'});
    try {
      await _auth.signInWithPopup(provider);
      return const Success(null);
    } on FirebaseAuthException catch (e) {
      return FailureResult(Failure(_kindFor(e.code), code: e.code));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<String?> idToken({bool forceRefresh = false}) async =>
      _auth.currentUser?.getIdToken(forceRefresh);

  static AuthUser? _toAuthUser(User? user) {
    final email = user?.email;
    if (user == null || email == null) return null;
    return AuthUser(
      uid: user.uid,
      email: email.toLowerCase(),
      displayName: user.displayName,
    );
  }

  static FailureKind _kindFor(String code) => switch (code) {
    'popup-blocked' => FailureKind.popupBlocked,
    'popup-closed-by-user' ||
    'cancelled-popup-request' ||
    'user-cancelled' => FailureKind.cancelled,
    'network-request-failed' => FailureKind.network,
    _ => FailureKind.unknown,
  };
}
