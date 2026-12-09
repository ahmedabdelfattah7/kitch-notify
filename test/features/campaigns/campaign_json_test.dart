import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/features/campaigns/data/models/campaign_json.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/campaign.dart';
import 'package:kitch_notify/features/compose/domain/entities/tap_target.dart';
import 'package:kitch_notify/features/session/domain/entities/member.dart';

import '../../helpers/campaign_fakes.dart';
import '../../helpers/content_fakes.dart';

Map<String, Object?> campaignJson({
  String id = '11111111-1111-4111-8111-111111111111',
  Object? target = const {
    'kind': 'recipe',
    'en': {'id': '27795'},
    'ar': {'id': '27796'},
  },
}) => {
  'id': id,
  'status': 'scheduled',
  'mode': 'dry_run',
  'audience': 'android',
  'target': target,
  'picked': {
    'en': {'id': '27795', 'title': 'Mexican Chicken Fattah', 'imageUrl': null},
    'ar': null,
  },
  'content': {'title': 'Hi', 'body': 'There', 'imageUrl': null},
  'data': {'type': 'recipe', 'recipeId_en': '27795', 'campaignId': id},
  'sendAt': '2026-12-09T18:30:00.000Z',
  'createdAt': '2026-12-09T16:00:00.000Z',
  'createdBy': {'email': 'sara@gokitch.com', 'name': 'Sara Ali'},
  'sentAt': null,
  'messageId': null,
  'error': null,
  'cancelledAt': null,
  'cancelledBy': null,
};

void main() {
  group('campaignFromJson', () {
    test('reads every field and takes titles from picked', () {
      final campaign = campaignFromJson(campaignJson());

      expect(campaign.status, CampaignStatus.scheduled);
      expect(campaign.mode, PushMode.dryRun);
      expect(campaign.audience, Audience.android);
      expect(campaign.target.destination, TapDestination.recipe);
      expect(campaign.target.en?.title, 'Mexican Chicken Fattah');
      expect(campaign.target.ar?.id, '27796');
      expect(campaign.target.ar?.title, '#27796');
      expect(campaign.sendAt, DateTime.utc(2026, 12, 9, 18, 30));
      expect(campaign.createdBy.name, 'Sara Ali');
      expect(campaign.data['campaignId'], campaign.id);
      expect(campaign.isScheduled, isTrue);
    });

    test('names the label its push has in Firebase Reports', () {
      final campaign = campaignFromJson(campaignJson());
      expect(
        campaign.reportsLabel,
        'kitch-notify-${campaign.id.substring(0, 8)}',
      );
      expect(
        campaign.reportsLabel,
        matches(RegExp(r'^[a-zA-Z0-9-_.~%]{1,50}$')),
      );
    });

    test('reads a chef target from its single id', () {
      final campaign = campaignFromJson(
        campaignJson(target: const {'kind': 'chef', 'id': '42'}),
      );
      expect(campaign.target.destination, TapDestination.chef);
      expect(campaign.target.en?.id, '42');
    });

    test('an unknown target kind is a format error', () {
      expect(
        () => campaignFromJson(campaignJson(target: const {'kind': 'shop'})),
        throwsFormatException,
      );
    });
  });

  test('a page drops malformed entries and keeps the cursor', () {
    final page = campaignPageFromJson({
      'items': [
        campaignJson(),
        {'id': 1},
      ],
      'nextCursor': 'abc',
    });
    expect(page.items, hasLength(1));
    expect(page.nextCursor, 'abc');
  });

  test('the overview reads its counts and next campaign', () {
    final stats = overviewFromJson({
      'sentLast7Days': 3,
      'scheduledCount': 1,
      'nextScheduled': campaignJson(),
      'recent': [campaignJson()],
    });
    expect(stats.sentLast7Days, 3);
    expect(stats.nextScheduled?.id, campaignJson()['id']);
    expect(stats.recent, hasLength(1));
  });

  test('team members read their role; an unknown role is a sender', () {
    final team = teamFromJson({
      'items': [
        {
          'email': 'a@gokitch.com',
          'role': 'admin',
          'bootstrap': true,
          'addedAt': null,
          'addedBy': null,
        },
        {'email': 'b@gokitch.com', 'role': 'owner'},
      ],
    });
    expect(team, hasLength(2));
    expect(team.first.role, MemberRole.admin);
    expect(team.first.bootstrap, isTrue);
    expect(team.last.role, MemberRole.sender);
  });

  test('a draft sends UTC times, trimmed text and what was picked', () {
    final json = campaignDraftToJson(
      CampaignDraft(
        id: 'id',
        audience: Audience.ios,
        target: fattahTarget,
        content: const PushContent(title: ' Hi ', body: 'There', imageUrl: ''),
        sendAt: DateTime.utc(2026, 12, 10, 9),
      ),
    );
    expect(json['audience'], 'ios');
    expect(json['sendAt'], '2026-12-10T09:00:00.000Z');
    expect(json['content'], {'title': 'Hi', 'body': 'There', 'imageUrl': null});
    expect(json['target'], {
      'kind': 'recipe',
      'en': {'id': '27795'},
      'ar': {'id': '27796'},
    });
    final picked = json['picked']! as Map<String, Object?>;
    expect((picked['en']! as Map)['title'], fattahEn.title);
  });

  test('a send-now draft has no sendAt', () {
    final json = campaignDraftToJson(
      const CampaignDraft(
        id: 'id',
        audience: Audience.all,
        target: TapTarget(TapDestination.home),
        content: hello,
      ),
    );
    expect(json.containsKey('sendAt'), isFalse);
    expect((json['picked']! as Map)['en'], isNull);
  });
}
