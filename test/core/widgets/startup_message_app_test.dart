import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/config/app_config.dart';
import 'package:kitch_notify/core/widgets/setup_needed_app.dart';

void main() {
  testWidgets('a failed start says so instead of a blank page', (tester) async {
    await tester.pumpWidget(const StartupFailedApp());
    await tester.pumpAndSettle();

    expect(find.text("Kitch Notify couldn't start"), findsOneWidget);
    expect(find.textContaining('Reload the page'), findsOneWidget);
  });

  testWidgets('a build without Firebase config names its environment', (
    tester,
  ) async {
    await tester.pumpWidget(
      SetupNeededApp(config: AppConfig.fromEnvironment()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Setup needed'), findsOneWidget);
  });
}
