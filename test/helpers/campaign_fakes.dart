import 'dart:async';

import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/campaign.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/notification_template.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/tap_target.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/team_member.dart';
import 'package:kitch_notify/features/campaigns/domain/repositories/campaign_repositories.dart';
import 'package:kitch_notify/features/session/domain/entities/member.dart';

import 'content_fakes.dart';

const saraPerson = Person(email: 'sara@gokitch.com', name: 'Sara Ali');

final fattahTarget = const TapTarget(
  TapDestination.recipe,
  en: fattahEn,
  ar: fattahAr,
);

const hello = PushContent(title: 'New this week', body: 'Try the fattah.');

/// A campaign with sensible defaults; override what the test cares about.
Campaign campaign({
  String id = '11111111-1111-4111-8111-111111111111',
  CampaignStatus status = CampaignStatus.sent,
  PushMode mode = PushMode.dryRun,
  Audience audience = Audience.all,
  PushContent content = hello,
  DateTime? createdAt,
  DateTime? sendAt,
  DateTime? sentAt,
  String? messageId,
  String? error,
}) => Campaign(
  id: id,
  status: status,
  mode: mode,
  audience: audience,
  target: fattahTarget,
  content: content,
  data: const {'type': 'recipe', 'recipeId_en': '27795'},
  createdAt: createdAt ?? DateTime.utc(2026, 12, 9, 10),
  createdBy: saraPerson,
  sendAt: sendAt,
  sentAt: sentAt,
  messageId: messageId,
  error: error,
);

NotificationTemplate template({
  String id = '22222222-2222-4222-8222-222222222222',
  String name = 'Weekly recipes',
  PushContent content = hello,
}) => NotificationTemplate(
  id: id,
  name: name,
  audience: Audience.android,
  target: fattahTarget,
  content: content,
  updatedAt: DateTime.utc(2026, 12, 8),
  updatedBy: saraPerson,
);

/// Answers from fields the test sets; records what was asked. A
/// [createGate] holds `create` open until the test completes it.
final class FakeCampaignRepository implements CampaignRepository {
  Result<Campaign>? createResult;
  Completer<void>? createGate;
  Result<TestSendResult> testResult = const Success(
    TestSendResult(mode: PushMode.dryRun, sentTo: TestDestination.testingTopic),
  );
  Result<Campaign>? byIdResult;
  Result<Campaign>? cancelResult;

  /// Holds `sendTest` open until the test completes it.
  Completer<void>? testGate;

  /// Holds `cancel` open until the test completes it.
  Completer<void>? cancelGate;
  Result<List<Campaign>> scheduledResult = const Success([]);
  Result<OverviewStats> overviewResult = const Success(
    OverviewStats(sentLast7Days: 0, scheduledCount: 0, recent: []),
  );

  /// Pages by cursor; null is the first page.
  final Map<String?, Result<CampaignPage>> pages = {
    null: const Success(CampaignPage(items: [])),
  };
  Completer<void>? historyGate;

  final List<CampaignDraft> created = [];
  final List<({TapTarget target, PushContent content, String? token})> tests =
      [];
  final List<String?> historyCalls = [];
  final List<String> cancelled = [];
  int scheduledCalls = 0;
  int overviewCalls = 0;

  final _changes = StreamController<void>.broadcast(sync: true);

  @override
  Stream<void> get changes => _changes.stream;

  /// Fires [changes], as the real repository does after a create or cancel.
  void notifyChanged() => _changes.add(null);

  @override
  Future<Result<Campaign>> create(CampaignDraft draft) async {
    created.add(draft);
    await createGate?.future;
    return createResult ??
        Success(
          campaign(
            id: draft.id,
            audience: draft.audience,
            content: draft.content,
            status: draft.sendAt == null
                ? CampaignStatus.sent
                : CampaignStatus.scheduled,
            sendAt: draft.sendAt,
          ),
        );
  }

  @override
  Future<Result<TestSendResult>> sendTest({
    required TapTarget target,
    required PushContent content,
    String? deviceToken,
  }) async {
    tests.add((target: target, content: content, token: deviceToken));
    await testGate?.future;
    return testResult;
  }

  @override
  Future<Result<CampaignPage>> history({String? cursor}) async {
    historyCalls.add(cursor);
    await historyGate?.future;
    return pages[cursor] ?? const Success(CampaignPage(items: []));
  }

  @override
  Future<Result<List<Campaign>>> scheduled() async {
    scheduledCalls++;
    return scheduledResult;
  }

  @override
  Future<Result<Campaign>> byId(String id) async =>
      byIdResult ?? Success(campaign(id: id));

  @override
  Future<Result<Campaign>> cancel(String id) async {
    cancelled.add(id);
    await cancelGate?.future;
    return cancelResult ??
        Success(campaign(id: id, status: CampaignStatus.cancelled));
  }

  @override
  Future<Result<OverviewStats>> overview() async {
    overviewCalls++;
    return overviewResult;
  }
}

final class FakeTemplateRepository implements TemplateRepository {
  Result<List<NotificationTemplate>> allResult = const Success([]);
  Result<NotificationTemplate>? byIdResult;
  final List<TemplateDraft> createdDrafts = [];
  final List<TemplateDraft> updatedDrafts = [];
  final List<String> deleted = [];
  int allCalls = 0;

  final _changes = StreamController<void>.broadcast(sync: true);

  @override
  Stream<void> get changes => _changes.stream;

  /// Fires [changes], as the real repository does after a save or delete.
  void notifyChanged() => _changes.add(null);

  NotificationTemplate _fromDraft(TemplateDraft draft) => NotificationTemplate(
    id: draft.id,
    name: draft.name,
    audience: draft.audience,
    target: draft.target,
    content: draft.content,
    updatedAt: DateTime.utc(2026, 12, 9),
    updatedBy: saraPerson,
  );

  @override
  Future<Result<List<NotificationTemplate>>> all() async {
    allCalls++;
    return allResult;
  }

  @override
  Future<Result<NotificationTemplate>> byId(String id) async =>
      byIdResult ?? Success(template(id: id));

  @override
  Future<Result<NotificationTemplate>> create(TemplateDraft draft) async {
    createdDrafts.add(draft);
    return Success(_fromDraft(draft));
  }

  @override
  Future<Result<NotificationTemplate>> update(TemplateDraft draft) async {
    updatedDrafts.add(draft);
    return Success(_fromDraft(draft));
  }

  @override
  Future<Result<void>> delete(String id) async {
    deleted.add(id);
    return const Success(null);
  }
}

final class FakeTeamRepository implements TeamRepository {
  Result<List<TeamMember>> allResult = const Success([
    TeamMember(
      email: 'sara@gokitch.com',
      name: 'Sara Ali',
      role: MemberRole.admin,
      bootstrap: true,
    ),
  ]);
  final List<({String email, MemberRole role, String? name})> saved = [];
  final List<String> removed = [];

  /// What `save` answers; by default the member as saved.
  Result<TeamMember>? saveResult;
  Result<void> removeResult = const Success(null);

  @override
  Future<Result<List<TeamMember>>> all() async => allResult;

  @override
  Future<Result<TeamMember>> save({
    required String email,
    required MemberRole role,
    String? name,
  }) async {
    saved.add((email: email, role: role, name: name));
    return saveResult ??
        Success(
          TeamMember(email: email, name: name, role: role, bootstrap: false),
        );
  }

  @override
  Future<Result<void>> remove(String email) async {
    removed.add(email);
    return removeResult;
  }
}
