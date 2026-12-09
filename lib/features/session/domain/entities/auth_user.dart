/// The Google account signed in with Firebase Auth, before the allowlist
/// check. Holds no token: the API client reads the token from the auth
/// repository when it sends a request.
final class AuthUser {
  const AuthUser({required this.uid, required this.email, this.displayName});

  final String uid;
  final String email;
  final String? displayName;
}
