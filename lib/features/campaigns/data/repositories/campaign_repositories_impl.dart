import '../../../../core/error/failure.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/result/result.dart';
import '../../../compose/domain/entities/tap_target.dart';
import '../../../session/domain/entities/member.dart';
import '../../domain/entities/campaign.dart';
import '../../domain/entities/notification_template.dart';
import '../../domain/entities/team_member.dart';
import '../../domain/repositories/campaign_repositories.dart';
import '../sources/campaign_remote_source.dart';

/// Maps transport errors to [Failure]s; nothing above sees `ApiException`.
Future<Result<T>> _guard<T>(Future<T> Function() call) async {
  try {
    return Success(await call());
  } on ApiException catch (e) {
    return FailureResult(e.toFailure());
  } on FormatException {
    return const FailureResult(Failure(FailureKind.server));
  }
}

final class CampaignRepositoryImpl implements CampaignRepository {
  const CampaignRepositoryImpl(this._remote);

  final CampaignRemoteSource _remote;

  @override
  Future<Result<Campaign>> create(CampaignDraft draft) =>
      _guard(() => _remote.create(draft));

  @override
  Future<Result<TestSendResult>> sendTest({
    required TapTarget target,
    required PushContent content,
    String? deviceToken,
  }) => _guard(
    () => _remote.sendTest(
      target: target,
      content: content,
      deviceToken: deviceToken,
    ),
  );

  @override
  Future<Result<CampaignPage>> history({String? cursor}) =>
      _guard(() => _remote.history(cursor: cursor));

  @override
  Future<Result<List<Campaign>>> scheduled() => _guard(_remote.scheduled);

  @override
  Future<Result<Campaign>> byId(String id) => _guard(() => _remote.byId(id));

  @override
  Future<Result<Campaign>> cancel(String id) =>
      _guard(() => _remote.cancel(id));

  @override
  Future<Result<OverviewStats>> overview() => _guard(_remote.overview);
}

final class TemplateRepositoryImpl implements TemplateRepository {
  const TemplateRepositoryImpl(this._remote);

  final TemplateRemoteSource _remote;

  @override
  Future<Result<List<NotificationTemplate>>> all() => _guard(_remote.all);

  @override
  Future<Result<NotificationTemplate>> byId(String id) =>
      _guard(() => _remote.byId(id));

  @override
  Future<Result<NotificationTemplate>> create(TemplateDraft draft) =>
      _guard(() => _remote.create(draft));

  @override
  Future<Result<NotificationTemplate>> update(TemplateDraft draft) =>
      _guard(() => _remote.update(draft));

  @override
  Future<Result<void>> delete(String id) => _guard(() => _remote.delete(id));
}

final class TeamRepositoryImpl implements TeamRepository {
  const TeamRepositoryImpl(this._remote);

  final TeamRemoteSource _remote;

  @override
  Future<Result<List<TeamMember>>> all() => _guard(_remote.all);

  @override
  Future<Result<TeamMember>> save({
    required String email,
    required MemberRole role,
    String? name,
  }) => _guard(() => _remote.save(email: email, role: role, name: name));

  @override
  Future<Result<void>> remove(String email) =>
      _guard(() => _remote.remove(email));
}
