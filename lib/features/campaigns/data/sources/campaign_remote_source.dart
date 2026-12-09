import '../../../../core/network/api_client.dart';
import '../../../compose/data/models/tap_target_dto.dart';
import '../../../compose/domain/entities/tap_target.dart';
import '../../../session/domain/entities/member.dart';
import '../../domain/entities/campaign.dart';
import '../../domain/entities/notification_template.dart';
import '../../domain/entities/team_member.dart';
import '../models/campaign_json.dart';

/// `/api/campaigns` and `/api/overview`. Throws `ApiException` on transport
/// errors and [FormatException] on a malformed body.
final class CampaignRemoteSource {
  const CampaignRemoteSource(this._client);

  final ApiClient _client;

  Future<Campaign> create(CampaignDraft draft) async => campaignFromBody(
    await _client.postJson('/campaigns', body: campaignDraftToJson(draft)),
  );

  Future<TestSendResult> sendTest({
    required TapTarget target,
    required PushContent content,
    String? deviceToken,
  }) async => testSendResultFromJson(
    await _client.postJson(
      '/campaigns/test',
      body: {
        'target': tapTargetToJson(target),
        'content': pushContentToJson(content),
        'token': ?deviceToken,
      },
    ),
  );

  Future<CampaignPage> history({String? cursor}) async => campaignPageFromJson(
    await _client.getJson(
      '/campaigns',
      query: {'view': 'history', 'limit': 20, 'cursor': ?cursor},
    ),
  );

  Future<List<Campaign>> scheduled() async => campaignPageFromJson(
    await _client.getJson('/campaigns', query: {'view': 'scheduled'}),
  ).items;

  Future<Campaign> byId(String id) async => campaignFromBody(
    await _client.getJson('/campaigns/${Uri.encodeComponent(id)}'),
  );

  Future<Campaign> cancel(String id) async => campaignFromBody(
    await _client.postJson('/campaigns/${Uri.encodeComponent(id)}/cancel'),
  );

  Future<OverviewStats> overview() async =>
      overviewFromJson(await _client.getJson('/overview'));
}

/// `/api/templates`.
final class TemplateRemoteSource {
  const TemplateRemoteSource(this._client);

  final ApiClient _client;

  Future<List<NotificationTemplate>> all() async =>
      templatesFromJson(await _client.getJson('/templates'));

  Future<NotificationTemplate> byId(String id) async => templateFromJson(
    (await _client.getJson(
      '/templates/${Uri.encodeComponent(id)}',
    ))['template'],
  );

  Future<NotificationTemplate> create(TemplateDraft draft) async =>
      templateFromJson(
        (await _client.postJson(
          '/templates',
          body: {'id': draft.id, ...templateDraftToJson(draft)},
        ))['template'],
      );

  Future<NotificationTemplate> update(TemplateDraft draft) async =>
      templateFromJson(
        (await _client.putJson(
          '/templates/${Uri.encodeComponent(draft.id)}',
          body: templateDraftToJson(draft),
        ))['template'],
      );

  Future<void> delete(String id) =>
      _client.delete('/templates/${Uri.encodeComponent(id)}');
}

/// `/api/members` (admins only).
final class TeamRemoteSource {
  const TeamRemoteSource(this._client);

  final ApiClient _client;

  Future<List<TeamMember>> all() async =>
      teamFromJson(await _client.getJson('/members'));

  Future<TeamMember> save({
    required String email,
    required MemberRole role,
    String? name,
  }) async => teamMemberFromJson(
    (await _client.putJson(
      '/members/${Uri.encodeComponent(email)}',
      body: {'role': role.name, 'name': ?name},
    ))['member'],
  );

  Future<void> remove(String email) =>
      _client.delete('/members/${Uri.encodeComponent(email)}');
}
