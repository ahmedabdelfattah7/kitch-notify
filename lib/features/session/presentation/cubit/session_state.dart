import '../../../../core/error/failure.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/entities/member.dart';

/// Where the signed-in session stands. The router redirects on it.
sealed class SessionState {
  const SessionState();
}

/// Startup: Firebase hasn't reported the persisted user yet.
final class SessionUnknown extends SessionState {
  const SessionUnknown();
}

final class SessionSignedOut extends SessionState {
  const SessionSignedOut();
}

/// Signed in with Google; asking the API whether the account is a member.
final class SessionChecking extends SessionState {
  const SessionChecking(this.user);
  final AuthUser user;
}

/// Signed in and on the team list.
final class SessionSignedIn extends SessionState {
  const SessionSignedIn(this.member);
  final Member member;
}

/// Signed in, but the account isn't on the team list.
final class SessionNoAccess extends SessionState {
  const SessionNoAccess(this.user);
  final AuthUser user;
}

/// Signed in, but the membership check failed (offline, server error).
final class SessionCheckFailed extends SessionState {
  const SessionCheckFailed(this.user, this.failure);
  final AuthUser user;
  final Failure failure;
}
