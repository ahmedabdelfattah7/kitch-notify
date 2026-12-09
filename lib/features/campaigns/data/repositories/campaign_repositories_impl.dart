import 'dart:async';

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

/// [_guard], then tells [changes] listeners the data may have moved. Even a
/// failure can mean that (a 409, or a timeout after the server acted).
Future<Result<T>> _changing<T>(
  StreamController<void> changes,
  Future<T> Function() call,
) async {
  final result = await _guard(call);
  changes.add(null);
  return result;
}

final class CampaignRepositoryImpl implements CampaignRepository {
  CampaignRepositoryImpl(this._remote);

  final CampaignRemoteSource _remote;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  /// Closes [changes]; the app's repositories live until it closes.
  // err-ignore: ERR-004 closes a stream controller; no I/O
  Future<void> dispose() => _changes.close();

  @override
  Future<Result<Campaign>> create(CampaignDraft draft) =>
      _changing(_changes, () => _remote.create(draft));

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
      _changing(_changes, () => _remote.cancel(id));

  @override
  Future<Result<OverviewStats>> overview() => _guard(_remote.overview);
}

final class TemplateRepositoryImpl implements TemplateRepository {
  TemplateRepositoryImpl(this._remote);

  final TemplateRemoteSource _remote;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  /// Closes [changes]; the app's repositories live until it closes.
  // err-ignore: ERR-004 closes a stream controller; no I/O
  Future<void> dispose() => _changes.close();

  @override
  Future<Result<List<NotificationTemplate>>> all() => _guard(_remote.all);

  @override
  Future<Result<NotificationTemplate>> byId(String id) =>
      _guard(() => _remote.byId(id));

  @override
  Future<Result<NotificationTemplate>> create(TemplateDraft draft) =>
      _changing(_changes, () => _remote.create(draft));

  @override
  Future<Result<NotificationTemplate>> update(TemplateDraft draft) =>
      _changing(_changes, () => _remote.update(draft));

  @override
  Future<Result<void>> delete(String id) =>
      _changing(_changes, () => _remote.delete(id));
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
