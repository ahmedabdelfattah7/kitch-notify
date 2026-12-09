import 'package:flutter/foundation.dart' show immutable;

import '../../../compose/domain/entities/tap_target.dart';
import 'campaign.dart';

/// A saved notification the team reuses. Its title and message may be
/// empty: a template can be a starting point.
@immutable
final class NotificationTemplate {
  const NotificationTemplate({
    required this.id,
    required this.name,
    required this.audience,
    required this.target,
    required this.content,
    required this.updatedAt,
    required this.updatedBy,
  });

  final String id;
  final String name;
  final Audience audience;
  final TapTarget target;
  final PushContent content;
  final DateTime updatedAt;
  final Person updatedBy;
}

/// A template to create or overwrite.
@immutable
final class TemplateDraft {
  const TemplateDraft({
    required this.id,
    required this.name,
    required this.audience,
    required this.target,
    required this.content,
  });

  final String id;
  final String name;
  final Audience audience;
  final TapTarget target;
  final PushContent content;
}
