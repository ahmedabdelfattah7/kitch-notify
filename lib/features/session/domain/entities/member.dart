/// What a team member may do in the dashboard.
enum MemberRole {
  /// Sends notifications and manages the team list.
  admin,

  /// Sends notifications.
  sender,
}

/// A signed-in user who is on the team allowlist.
final class Member {
  const Member({
    required this.email,
    required this.name,
    required this.role,
    this.photoUrl,
    this.push = const PushStatus(),
  });

  final String email;
  final String name;
  final MemberRole role;
  final String? photoUrl;

  /// Whether the server can send, and whether sends reach phones.
  final PushStatus push;

  bool get isAdmin => role == MemberRole.admin;
}

/// The server's push setup, from `GET /api/me`.
final class PushStatus {
  const PushStatus({this.live = false, this.ready = false});

  /// Sends reach phones. Otherwise Firebase only checks them (test mode).
  final bool live;

  /// The push key is configured and loads.
  final bool ready;
}
