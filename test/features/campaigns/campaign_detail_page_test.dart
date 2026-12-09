import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/campaign.dart';
import 'package:kitch_notify/features/campaigns/domain/repositories/campaign_repositories.dart';
import 'package:kitch_notify/features/campaigns/presentation/pages/campaign_detail_page.dart';
import 'package:kitch_notify/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/campaign_fakes.dart';

Future<void> _pumpDetail(WidgetTester tester, Campaign value) async {
  final repository = FakeCampaignRepository()..byIdResult = Success(value);
  await tester.pumpWidget(
    RepositoryProvider<CampaignRepository>.value(
      value: repository,
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(body: CampaignDetailPage(id: value.id)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  const id = '22a939ab-159f-48dc-92f6-87fa58b6154c';

  testWidgets('a live send shows its Firebase Reports label', (tester) async {
    await _pumpDetail(
      tester,
      campaign(
        id: id,
        mode: PushMode.live,
        sentAt: DateTime.utc(2026, 12, 9, 19, 58),
        messageId: 'projects/kitch-app-30fd7/messages/1',
      ),
    );

    expect(find.text('Firebase Reports label'), findsOneWidget);
    expect(find.text('kitch-notify-22a939ab'), findsOneWidget);
  });

  testWidgets('a test-mode send has no Reports label', (tester) async {
    await _pumpDetail(
      tester,
      campaign(id: id, messageId: 'projects/kitch-app-30fd7/messages/1'),
    );

    expect(find.text('Firebase Reports label'), findsNothing);
  });
}
