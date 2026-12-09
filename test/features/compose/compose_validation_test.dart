import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/features/compose/domain/compose_validation.dart';

void main() {
  group('validateSendAt', () {
    final now = DateTime(2026, 12, 9, 18, 2);

    SendAtError? inFuture(Duration lead) => validateSendAt(now.add(lead), now);

    test('a schedule needs a time', () {
      expect(validateSendAt(null, now), SendAtError.missing);
    });

    test('just under five minutes ahead is too soon', () {
      expect(
        inFuture(const Duration(minutes: 4, seconds: 59)),
        SendAtError.tooSoon,
      );
    });

    test('exactly five minutes ahead is fine', () {
      expect(inFuture(const Duration(minutes: 5)), isNull);
    });

    test('exactly 60 days ahead is fine', () {
      expect(inFuture(const Duration(days: 60)), isNull);
    });

    test('a minute past 60 days is too far', () {
      expect(
        inFuture(const Duration(days: 60, minutes: 1)),
        SendAtError.tooFar,
      );
    });
  });
}
