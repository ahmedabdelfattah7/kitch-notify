import 'package:flutter/foundation.dart' show immutable;

import '../../../session/domain/entities/member.dart';
import 'campaign.dart';

/// Someone on the team allowlist.
@immutable
final class TeamMember {
  const TeamMember({
    required this.email,
    required this.role,
    required this.bootstrap,
    this.name,
    this.addedAt,
    this.addedBy,
  });

  final String email;
  final String? name;
  final MemberRole role;

  /// An admin set in the server's configuration: can't be changed here.
  final bool bootstrap;
  final DateTime? addedAt;
  final Person? addedBy;
}
