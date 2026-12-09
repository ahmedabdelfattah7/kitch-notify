import '../../../compose/data/models/content_item_dto.dart';
import '../../../compose/data/models/tap_target_dto.dart';
import '../../../compose/domain/entities/content_item.dart';
import '../../../compose/domain/entities/tap_target.dart';
import '../../../session/domain/entities/member.dart';
import '../../domain/entities/campaign.dart';
import '../../domain/entities/notification_template.dart';
import '../../domain/entities/team_member.dart';

// Parsers and serializers for the campaign, template and team API
// (docs/API.md). Parsers throw [FormatException] when a body doesn't match
// the contract; list parsers drop malformed entries instead.

Campaign campaignFromJson(Object? json) => switch (json) {
  {
    'id': final String id,
    'status': final String status,
    'audience': final String audience,
    'content': final Object? content,
    'createdAt': final String createdAt,
    'createdBy': final Object? createdBy,
  } =>
    Campaign(
      id: id,
      status: _enumByName(CampaignStatus.values, status),
      mode: json['mode'] == 'live' ? PushMode.live : PushMode.dryRun,
      audience: _enumByName(Audience.values, audience),
      target: tapTargetFromJson(json['target'], json['picked']),
      content: pushContentFromJson(content),
      data: _stringMap(json['data']),
      createdAt: _date(createdAt),
      createdBy: _person(createdBy),
      sendAt: _dateOrNull(json['sendAt']),
      sentAt: _dateOrNull(json['sentAt']),
      messageId: _stringOrNull(json['messageId']),
      error: _stringOrNull(json['error']),
      cancelledAt: _dateOrNull(json['cancelledAt']),
      cancelledBy: switch (json['cancelledBy']) {
        final Map<String, Object?> person => _person(person),
        _ => null,
      },
    ),
  _ => throw const FormatException('Unexpected campaign'),
};

/// `{ campaign }` bodies.
Campaign campaignFromBody(Map<String, Object?> body) =>
    campaignFromJson(body['campaign']);

CampaignPage campaignPageFromJson(Map<String, Object?> body) => switch (body) {
  {'items': final List<Object?> items} => CampaignPage(
    items: _parseEach(items, campaignFromJson),
    nextCursor: _stringOrNull(body['nextCursor']),
  ),
  _ => throw const FormatException('Unexpected campaign list'),
};

OverviewStats overviewFromJson(Map<String, Object?> body) => switch (body) {
  {
    'sentLast7Days': final int sent,
    'scheduledCount': final int scheduled,
    'recent': final List<Object?> recent,
  } =>
    OverviewStats(
      sentLast7Days: sent,
      scheduledCount: scheduled,
      nextScheduled: body['nextScheduled'] == null
          ? null
          : campaignFromJson(body['nextScheduled']),
      recent: _parseEach(recent, campaignFromJson),
    ),
  _ => throw const FormatException('Unexpected overview'),
};

TestSendResult testSendResultFromJson(Map<String, Object?> body) =>
    TestSendResult(
      mode: body['mode'] == 'live' ? PushMode.live : PushMode.dryRun,
      sentTo: body['sentTo'] == 'device'
          ? TestDestination.device
          : TestDestination.testingTopic,
    );

NotificationTemplate templateFromJson(Object? json) => switch (json) {
  {
    'id': final String id,
    'name': final String name,
    'audience': final String audience,
    'content': final Object? content,
    'updatedAt': final String updatedAt,
    'updatedBy': final Object? updatedBy,
  } =>
    NotificationTemplate(
      id: id,
      name: name,
      audience: _enumByName(Audience.values, audience),
      target: tapTargetFromJson(json['target'], json['picked']),
      content: pushContentFromJson(content),
      updatedAt: _date(updatedAt),
      updatedBy: _person(updatedBy),
    ),
  _ => throw const FormatException('Unexpected template'),
};

List<NotificationTemplate> templatesFromJson(Map<String, Object?> body) =>
    switch (body) {
      {'items': final List<Object?> items} => _parseEach(
        items,
        templateFromJson,
      ),
      _ => throw const FormatException('Unexpected template list'),
    };

TeamMember teamMemberFromJson(Object? json) => switch (json) {
  {'email': final String email, 'role': final String role} => TeamMember(
    email: email,
    name: _stringOrNull(json['name']),
    role: role == 'admin' ? MemberRole.admin : MemberRole.sender,
    bootstrap: json['bootstrap'] == true,
    addedAt: _dateOrNull(json['addedAt']),
    addedBy: switch (json['addedBy']) {
      final Map<String, Object?> person => _person(person),
      _ => null,
    },
  ),
  _ => throw const FormatException('Unexpected team member'),
};

List<TeamMember> teamFromJson(Map<String, Object?> body) => switch (body) {
  {'items': final List<Object?> items} => _parseEach(items, teamMemberFromJson),
  _ => throw const FormatException('Unexpected team list'),
};

PushContent pushContentFromJson(Object? json) => switch (json) {
  {'title': final String title, 'body': final String body} => PushContent(
    title: title,
    body: body,
    imageUrl: switch (json['imageUrl']) {
      final String url when url.startsWith('https://') => url,
      _ => null,
    },
  ),
  _ => throw const FormatException('Unexpected content'),
};

/// Rebuilds a [TapTarget] from the API's `target` and the `picked` items
/// shown when it was chosen. Ids come from `target`; titles and images from
/// `picked` when they match.
TapTarget tapTargetFromJson(Object? target, Object? picked) {
  final kind = switch (target) {
    {'kind': final String kind} => kind,
    _ => throw const FormatException('Unexpected target'),
  };
  final shown = switch (picked) {
    final Map<String, Object?> map => (
      en: contentItemOrNull(map['en']),
      ar: contentItemOrNull(map['ar']),
    ),
    _ => (en: null, ar: null),
  };
  final map = target as Map<String, Object?>;

  ContentItem? item(Object? ref, ContentItem? display, {bool chef = false}) {
    final id = switch (ref) {
      {'id': final String id} => id,
      final String id when chef => id,
      _ => null,
    };
    if (id == null) return null;
    final title = switch (ref) {
      {'title': final String title} when title.isNotEmpty => title,
      _ => null,
    };
    final taxonomy = CategoryTaxonomy.fromSlug(
      map['taxonomy'] is String ? map['taxonomy']! as String : null,
    );
    if (display != null && display.id == id) {
      return ContentItem(
        id: id,
        title: display.title,
        imageUrl: display.imageUrl,
        taxonomy: taxonomy ?? display.taxonomy,
      );
    }
    return ContentItem(id: id, title: title ?? '#$id', taxonomy: taxonomy);
  }

  return switch (kind) {
    'home' => const TapTarget(TapDestination.home),
    'favourites' => const TapTarget(TapDestination.favourites),
    'recipe' => TapTarget(
      TapDestination.recipe,
      en: item(map['en'], shown.en),
      ar: item(map['ar'], shown.ar),
    ),
    'brand' => TapTarget(
      TapDestination.brand,
      en: item(map['en'], shown.en),
      ar: item(map['ar'], shown.ar),
    ),
    'category' => TapTarget(
      TapDestination.category,
      en: item(map['en'], shown.en),
      ar: item(map['ar'], shown.ar),
    ),
    'chef' => TapTarget(
      TapDestination.chef,
      en: item(map['id'], shown.en, chef: true),
      ar: item(map['id'], shown.ar ?? shown.en, chef: true),
    ),
    _ => throw const FormatException('Unknown target kind'),
  };
}

/// The `picked` body for [target]: what the sender saw, for display later.
Map<String, Object?> pickedToJson(TapTarget target) => {
  'en': target.en == null ? null : contentItemToJson(target.en!),
  'ar': target.ar == null ? null : contentItemToJson(target.ar!),
};

Map<String, Object?> pushContentToJson(PushContent content) => {
  'title': content.title.trim(),
  'body': content.body.trim(),
  'imageUrl': switch (content.imageUrl?.trim()) {
    final String url when url.isNotEmpty => url,
    _ => null,
  },
};

Map<String, Object?> campaignDraftToJson(CampaignDraft draft) => {
  'id': draft.id,
  'audience': draft.audience.name,
  'target': tapTargetToJson(draft.target),
  'picked': pickedToJson(draft.target),
  'content': pushContentToJson(draft.content),
  if (draft.sendAt != null) 'sendAt': draft.sendAt!.toUtc().toIso8601String(),
};

Map<String, Object?> templateDraftToJson(TemplateDraft draft) => {
  'name': draft.name.trim(),
  'audience': draft.audience.name,
  'target': tapTargetToJson(draft.target),
  'picked': pickedToJson(draft.target),
  'content': pushContentToJson(draft.content),
};

T _enumByName<T extends Enum>(List<T> values, String name) =>
    values.asNameMap()[name] ?? (throw FormatException('Unknown value', name));

List<T> _parseEach<T>(List<Object?> items, T Function(Object?) parse) => [
  for (final item in items)
    if (_tryParse(item, parse) case final T parsed) parsed,
];

T? _tryParse<T>(Object? item, T Function(Object?) parse) {
  try {
    return parse(item);
  } on FormatException {
    return null;
  }
}

Person _person(Object? json) => switch (json) {
  {'email': final String email} => Person(
    email: email,
    name: switch (json['name']) {
      final String name when name.trim().isNotEmpty => name.trim(),
      _ => email,
    },
  ),
  _ => throw const FormatException('Unexpected person'),
};

DateTime _date(String raw) =>
    DateTime.tryParse(raw) ?? (throw FormatException('Bad date', raw));

DateTime? _dateOrNull(Object? raw) =>
    raw is String ? DateTime.tryParse(raw) : null;

String? _stringOrNull(Object? raw) =>
    raw is String && raw.isNotEmpty ? raw : null;

Map<String, String> _stringMap(Object? raw) => switch (raw) {
  final Map<String, Object?> map => {
    for (final MapEntry(:key, :value) in map.entries)
      if (value is String) key: value,
  },
  _ => const {},
};
