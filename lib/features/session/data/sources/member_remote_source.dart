import '../../../../core/network/api_client.dart';
import '../models/member_dto.dart';

/// Calls the dashboard API for the signed-in member.
final class MemberRemoteSource {
  const MemberRemoteSource(this._client);

  final ApiClient _client;

  /// Throws `ApiException` on transport errors and [FormatException] on a
  /// malformed body.
  Future<MemberDto> fetchMe() async =>
      MemberDto.fromJson(await _client.getJson('/me'));
}
