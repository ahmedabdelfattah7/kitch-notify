import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/error/failure.dart';
import 'package:kitch_notify/core/network/api_client.dart';
import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/features/campaigns/data/repositories/campaign_repositories_impl.dart';
import 'package:kitch_notify/features/campaigns/data/sources/campaign_remote_source.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/campaign.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/notification_template.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/team_member.dart';
import 'package:kitch_notify/features/session/domain/entities/member.dart';

import '../../helpers/campaign_bodies.dart';
import '../../helpers/campaign_fakes.dart';
import '../../helpers/fake_http.dart';

final campaignBody = jsonEncode({'campaign': campaignJson()});
final templateBody = jsonEncode({'template': templateJson()});
const emptyList = '{"items":[]}';

final draft = CampaignDraft(
  id: '11111111-1111-4111-8111-111111111111',
  audience: Audience.ios,
  target: fattahTarget,
  content: hello,
  sendAt: DateTime.utc(2026, 12, 10, 9),
);

final templateDraft = TemplateDraft(
  id: '22222222-2222-4222-8222-222222222222',
  name: 'Weekly recipes',
  audience: Audience.ios,
  target: fattahTarget,
  content: hello,
);

ApiClient clientOver(FakeHttpAdapter adapter) =>
    ApiClient.withDio(dioOver(adapter));

/// Counts a repository's change events, letting pending ones arrive first.
final class ChangeCounter {
  ChangeCounter(Stream<void> changes) {
    final subscription = changes.listen((_) => _count++);
    addTearDown(subscription.cancel);
  }

  int _count = 0;

  Future<int> get count async {
    await pumpEventQueue();
    return _count;
  }
}

void main() {
  group('CampaignRepositoryImpl', () {
    late FakeHttpAdapter adapter;
    late CampaignRepositoryImpl repository;

    setUp(() {
      adapter = FakeHttpAdapter(body: campaignBody);
      repository = CampaignRepositoryImpl(
        CampaignRemoteSource(clientOver(adapter)),
      );
      addTearDown(repository.dispose);
    });

    test('create posts the draft with its audience and UTC time', () async {
      final result = await repository.create(draft);

      expect(result, isA<Success<Campaign>>());
      expect(adapter.last.method, 'POST');
      expect(adapter.last.path, '/campaigns');
      final body = adapter.last.data! as Map<String, Object?>;
      expect(body['id'], draft.id);
      expect(body['audience'], 'ios');
      expect(body['sendAt'], '2026-12-10T09:00:00.000Z');
    });

    test('a repeated campaign id is a conflict', () async {
      adapter.answerNext(409, '{"error":"duplicate"}');

      final result = await repository.create(draft);

      final failure = (result as FailureResult<Campaign>).failure;
      expect(failure.kind, FailureKind.conflict);
      expect(failure.code, 'duplicate');
    });

    test('a campaign missing its fields is a server failure', () async {
      adapter.answerNext(200, '{"campaign":{}}');

      final result = await repository.create(draft);

      expect(
        (result as FailureResult<Campaign>).failure.kind,
        FailureKind.server,
      );
    });

    test('cancel puts the id safely in the path', () async {
      await repository.cancel('a/b c');

      expect(adapter.last.method, 'POST');
      expect(adapter.last.path, '/campaigns/a%2Fb%20c/cancel');
    });

    test('scheduled asks for the scheduled view', () async {
      adapter.answerNext(200, emptyList);

      final result = await repository.scheduled();

      expect((result as Success<List<Campaign>>).value, isEmpty);
      expect(adapter.last.path, '/campaigns');
      expect(adapter.last.queryParameters, {'view': 'scheduled'});
    });

    test('create and cancel each announce a change', () async {
      final changes = ChangeCounter(repository.changes);

      await repository.create(draft);
      expect(await changes.count, 1);

      await repository.cancel(draft.id);
      expect(await changes.count, 2);
    });

    test('a failed create or cancel still announces a change', () async {
      // A 409, or a timeout after the server acted, can mean it changed.
      final changes = ChangeCounter(repository.changes);
      adapter
        ..answerNext(409, '{"error":"duplicate"}')
        ..answerNext(409, '{"error":"not_scheduled"}');

      expect(await repository.create(draft), isA<FailureResult<Campaign>>());
      expect(await changes.count, 1);

      expect(await repository.cancel(draft.id), isA<FailureResult<Campaign>>());
      expect(await changes.count, 2);
    });

    test('reading campaigns announces nothing', () async {
      final changes = ChangeCounter(repository.changes);

      adapter.answerNext(200, emptyList);
      await repository.history();
      adapter.answerNext(200, emptyList);
      await repository.scheduled();
      await repository.byId(draft.id);

      expect(await changes.count, 0);
    });
  });

  group('TemplateRepositoryImpl', () {
    late FakeHttpAdapter adapter;
    late TemplateRepositoryImpl repository;

    setUp(() {
      adapter = FakeHttpAdapter(body: templateBody);
      repository = TemplateRepositoryImpl(
        TemplateRemoteSource(clientOver(adapter)),
      );
      addTearDown(repository.dispose);
    });

    test('create, update and delete each announce a change', () async {
      final changes = ChangeCounter(repository.changes);

      await repository.create(templateDraft);
      expect(await changes.count, 1);

      await repository.update(templateDraft);
      expect(await changes.count, 2);

      adapter.answerNext(200, '{"ok":true}');
      await repository.delete(templateDraft.id);
      expect(await changes.count, 3);
    });

    test('reading templates announces nothing', () async {
      final changes = ChangeCounter(repository.changes);

      await repository.byId(templateDraft.id);
      adapter.answerNext(200, emptyList);
      await repository.all();

      expect(await changes.count, 0);
    });
  });

  test('saving a team member puts the role at their encoded email', () async {
    final adapter = FakeHttpAdapter(
      body: jsonEncode({
        'member': {
          'email': 'amr+test@gokitch.com',
          'name': 'Amr',
          'role': 'admin',
        },
      }),
    );
    final repository = TeamRepositoryImpl(
      TeamRemoteSource(clientOver(adapter)),
    );

    final result = await repository.save(
      email: 'amr+test@gokitch.com',
      role: MemberRole.admin,
      name: 'Amr',
    );

    expect((result as Success<TeamMember>).value.role, MemberRole.admin);
    expect(adapter.last.method, 'PUT');
    expect(adapter.last.path, '/members/amr%2Btest%40gokitch.com');
    expect(adapter.last.data, {'role': 'admin', 'name': 'Amr'});
  });
}
