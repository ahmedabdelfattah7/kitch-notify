import '../../../../core/result/result.dart';
import '../entities/auth_user.dart';

/// Google sign-in through Firebase Auth.
abstract interface class AuthRepository {
  /// Emits the signed-in user, or null when signed out. Emits the current
  /// value first.
  Stream<AuthUser?> authStateChanges();

  /// Opens the Google account picker. Completes once Firebase has a user;
  /// [authStateChanges] then emits it.
  Future<Result<void>> signInWithGoogle();

  Future<void> signOut();

  /// The current user's Firebase ID token, or null when signed out.
  Future<String?> idToken({bool forceRefresh = false});
}
