import '../../../../core/result/result.dart';
import '../entities/member.dart';

/// The signed-in user's team membership, checked by the API.
abstract interface class MemberRepository {
  /// Fails with `FailureKind.forbidden` and code `not_member` when the
  /// account isn't on the team list.
  Future<Result<Member>> fetchCurrentMember();
}
