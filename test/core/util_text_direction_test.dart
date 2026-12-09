import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/util/text_direction.dart';

void main() {
  test('English text runs left to right, whatever the UI language', () {
    expect(textDirectionOf('New recipes this week!'), TextDirection.ltr);
  });

  test('Arabic text runs right to left, whatever the UI language', () {
    expect(textDirectionOf('وصفات جديدة هذا الأسبوع!'), TextDirection.rtl);
  });

  test('text with no letters follows the UI', () {
    expect(textDirectionOf(''), isNull);
    expect(textDirectionOf('50% !'), isNull);
  });
}
