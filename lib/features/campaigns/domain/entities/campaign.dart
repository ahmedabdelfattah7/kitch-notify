import 'package:flutter/foundation.dart' show immutable;

import '../../../compose/domain/entities/tap_target.dart';

/// Who receives a notification. The Kitch app subscribes each production
/// install to its platform's topic.
enum Audience { all, android, ios }

/// Where a campaign is in its life.
enum CampaignStatus {
  /// Waiting for its time.
  scheduled,

  /// Being sent right now.
  sending,
  sent,
  failed,
  cancelled,
}

/// Whether a send reached phones. In [dryRun] Firebase checks the message
/// and the key, and nobody receives it.
enum PushMode { live, dryRun }

/// A team member, as recorded on a campaign or template.
@immutable
final class Person {
  const Person({required this.email, required this.name});

  final String email;
  final String name;

  /// "Name (email)", or just the email when there's no name.
  String get label =>
      name.trim().isEmpty || name == email ? email : '$name ($email)';
}

/// What people see in the notification.
@immutable
final class PushContent {
  const PushContent({required this.title, required this.body, this.imageUrl});

  final String title;
  final String body;

  /// Shown on Android only (the iOS app has no notification extension).
  final String? imageUrl;
}

/// A notification the team sent, is sending, or scheduled.
@immutable
final class Campaign {
  const Campaign({
    required this.id,
    required this.status,
    required this.mode,
    required this.audience,
    required this.target,
    required this.content,
    required this.data,
    required this.createdAt,
    required this.createdBy,
    this.sendAt,
    this.sentAt,
    this.messageId,
    this.error,
    this.cancelledAt,
    this.cancelledBy,
  });

  final String id;
  final CampaignStatus status;
  final PushMode mode;
  final Audience audience;

  /// Where it leads, with the picked items' titles for display.
  final TapTarget target;
  final PushContent content;

  /// The custom data the Kitch app received.
  final Map<String, String> data;
  final DateTime createdAt;
  final Person createdBy;

  /// Set when it was scheduled.
  final DateTime? sendAt;
  final DateTime? sentAt;

  /// Firebase's id for the sent message.
  final String? messageId;

  /// The API's code for why it failed.
  final String? error;
  final DateTime? cancelledAt;
  final Person? cancelledBy;

  bool get isScheduled => status == CampaignStatus.scheduled;

  /// When it went (or goes) out, for sorting and display.
  DateTime get when => sentAt ?? sendAt ?? createdAt;

  /// The analytics label its push carries, to filter the Firebase console's
  /// Messaging → Reports tab. API sends never appear under Campaigns there.
  /// Matches the API's `campaignAnalyticsLabel`.
  String get reportsLabel =>
      'kitch-notify-${id.length <= 8 ? id : id.substring(0, 8)}';
}

/// A notification to create: send now, or at [sendAt].
@immutable
final class CampaignDraft {
  const CampaignDraft({
    required this.id,
    required this.audience,
    required this.target,
    required this.content,
    this.sendAt,
  });

  /// Created by the dashboard, so a retried submit can't send twice.
  final String id;
  final Audience audience;
  final TapTarget target;
  final PushContent content;
  final DateTime? sendAt;
}

/// One page of the campaign history.
@immutable
final class CampaignPage {
  const CampaignPage({required this.items, this.nextCursor});

  final List<Campaign> items;

  /// Pass back to load the next page; null on the last page.
  final String? nextCursor;
}

/// The numbers on the Overview screen.
@immutable
final class OverviewStats {
  const OverviewStats({
    required this.sentLast7Days,
    required this.scheduledCount,
    required this.recent,
    this.nextScheduled,
  });

  final int sentLast7Days;
  final int scheduledCount;
  final Campaign? nextScheduled;

  /// The newest campaigns, newest first.
  final List<Campaign> recent;
}

/// Where a test send went.
enum TestDestination {
  /// The `kitch-testing` topic: phones running a debug build.
  testingTopic,

  /// One phone, by its Firebase registration token.
  device,
}

/// The result of a test send.
@immutable
final class TestSendResult {
  const TestSendResult({required this.mode, required this.sentTo});

  final PushMode mode;
  final TestDestination sentTo;
}
