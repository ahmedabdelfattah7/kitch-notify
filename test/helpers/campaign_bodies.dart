// JSON bodies as the API sends them (docs/API.md).

/// A scheduled campaign; override what the test cares about.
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

/// A saved template for Android phones; override what the test cares about.
Map<String, Object?> templateJson({
  String id = '22222222-2222-4222-8222-222222222222',
  String audience = 'android',
}) => {
  'id': id,
  'name': 'Weekly recipes',
  'audience': audience,
  'target': const {
    'kind': 'recipe',
    'en': {'id': '27795'},
    'ar': {'id': '27796'},
  },
  'picked': const {
    'en': {'id': '27795', 'title': 'Mexican Chicken Fattah', 'imageUrl': null},
    'ar': null,
  },
  'content': const {'title': 'Hi', 'body': 'There', 'imageUrl': null},
  'updatedAt': '2026-12-08T10:00:00.000Z',
  'updatedBy': const {'email': 'sara@gokitch.com', 'name': 'Sara Ali'},
};
