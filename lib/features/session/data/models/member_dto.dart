import '../../domain/entities/member.dart';

/// `GET /api/me` response body.
final class MemberDto {
  const MemberDto({
    required this.email,
    required this.name,
    required this.role,
    this.photoUrl,
    this.push = const PushStatus(),
  });

  /// Throws [FormatException] when the body doesn't match the contract.
  factory MemberDto.fromJson(Map<String, Object?> json) => switch (json) {
    {'email': final String email, 'role': final String role} => MemberDto(
      email: email,
      name: switch (json['name']) {
        final String name when name.trim().isNotEmpty => name.trim(),
        _ => email,
      },
      role: role,
      photoUrl: switch (json['photoUrl']) {
        final String url when url.startsWith('https://') => url,
        _ => null,
      },
      push: switch (json['push']) {
        {'mode': final String mode, 'ready': final bool ready} => PushStatus(
          live: mode == 'live',
          ready: ready,
        ),
        _ => const PushStatus(),
      },
    ),
    _ => throw const FormatException('Unexpected /me response'),
  };

  final String email;
  final String name;
  final String role;
  final String? photoUrl;
  final PushStatus push;

  /// Unknown roles fall back to the least privileged one.
  Member toEntity() => Member(
    email: email,
    name: name,
    role: role == 'admin' ? MemberRole.admin : MemberRole.sender,
    photoUrl: photoUrl,
    push: push,
  );
}
