import '../../../../core/result/result.dart';
import '../../../compose/domain/entities/tap_target.dart';
import '../../../session/domain/entities/member.dart';
import '../entities/campaign.dart';
import '../entities/notification_template.dart';
import '../entities/team_member.dart';

/// Sending, scheduling and looking back at notifications.
abstract interface class CampaignRepository {
  /// Sends [draft] now, or schedules it when it has a `sendAt`. A failed
  /// send is still a [Success]: the campaign records the failure.
  Future<Result<Campaign>> create(CampaignDraft draft);

  /// Sends the message to test phones: the `kitch-testing` topic, or the
  /// one phone with [deviceToken]. Not recorded.
  Future<Result<TestSendResult>> sendTest({
    required TapTarget target,
    required PushContent content,
    String? deviceToken,
  });

  /// Every campaign, newest first, a page at a time.
  Future<Result<CampaignPage>> history({String? cursor});

  /// Campaigns waiting to go out, soonest first.
  Future<Result<List<Campaign>>> scheduled();

  Future<Result<Campaign>> byId(String id);

  /// Stops a scheduled campaign from going out.
  Future<Result<Campaign>> cancel(String id);

  /// Fires after this app creates or cancels a campaign (whatever the
  /// result), so screens that show campaigns can refresh. Sends by the
  /// server's own timer don't fire it.
  Stream<void> get changes;

  Future<Result<OverviewStats>> overview();
}

/// Saved notifications.
abstract interface class TemplateRepository {
  /// Newest change first.
  Future<Result<List<NotificationTemplate>>> all();

  Future<Result<NotificationTemplate>> byId(String id);

  Future<Result<NotificationTemplate>> create(TemplateDraft draft);

  /// Overwrites the template with [draft]'s id.
  Future<Result<NotificationTemplate>> update(TemplateDraft draft);

  Future<Result<void>> delete(String id);

  /// Fires after this app saves or deletes a template, so the template list
  /// can refresh.
  Stream<void> get changes;
}

/// The team allowlist (admins only).
abstract interface class TeamRepository {
  Future<Result<List<TeamMember>>> all();

  /// Adds [email], or changes its role.
  Future<Result<TeamMember>> save({
    required String email,
    required MemberRole role,
    String? name,
  });

  Future<Result<void>> remove(String email);
}
