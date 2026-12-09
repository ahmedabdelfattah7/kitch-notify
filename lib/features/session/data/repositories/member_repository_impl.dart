import '../../../../core/error/failure.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/member.dart';
import '../../domain/repositories/member_repository.dart';
import '../sources/member_remote_source.dart';

final class MemberRepositoryImpl implements MemberRepository {
  const MemberRepositoryImpl(this._remote);

  final MemberRemoteSource _remote;

  @override
  Future<Result<Member>> fetchCurrentMember() async {
    try {
      final dto = await _remote.fetchMe();
      return Success(dto.toEntity());
    } on ApiException catch (e) {
      return FailureResult(e.toFailure());
    } on FormatException {
      return const FailureResult(Failure(FailureKind.server));
    }
  }
}
