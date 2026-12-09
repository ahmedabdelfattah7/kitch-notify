import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/campaign.dart';
import 'package:kitch_notify/features/campaigns/domain/repositories/campaign_repositories.dart';
import 'package:kitch_notify/features/compose/domain/entities/content_item.dart';
import 'package:kitch_notify/features/compose/domain/repositories/content_repository.dart';
import 'package:kitch_notify/features/compose/presentation/pages/compose_page.dart';
import 'package:kitch_notify/features/compose/presentation/widgets/notification_preview.dart';
import 'package:kitch_notify/features/session/domain/entities/member.dart';
import 'package:kitch_notify/features/session/presentation/cubit/session_cubit.dart';
import 'package:kitch_notify/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/campaign_fakes.dart';
import '../../helpers/content_fakes.dart';
import '../../helpers/fakes.dart';

const readyToSend = Member(
  email: 'sara@gokitch.com',
  name: 'Sara Ali',
  role: MemberRole.sender,
  push: PushStatus(ready: true),
);

const sendingLive = Member(
  email: 'sara@gokitch.com',
  name: 'Sara Ali',
  role: MemberRole.sender,
  push: PushStatus(live: true, ready: true),
);

const dryRunNote =
    "Test mode: Firebase checks this notification but doesn't deliver it. "
    'No phone will show it.';
const liveWarning =
    "This goes to real people's phones and can't be taken back once sent.";

final class ComposeHarness {
  ComposeHarness(this.content, this.campaigns, this.templates);

  final FakeContentRepository content;
  final FakeCampaignRepository campaigns;
  final FakeTemplateRepository templates;
}

/// Pumps the real compose page, signed in as [member], over fakes.
Future<ComposeHarness> pumpCompose(
  WidgetTester tester, {
  Member member = readyToSend,
  String? templateId,
  FakeTemplateRepository? templates,
}) async {
  tester.view
    ..physicalSize = const Size(1400, 2400)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final harness = ComposeHarness(
    FakeContentRepository(),
    FakeCampaignRepository(),
    templates ?? FakeTemplateRepository(),
  );
  final auth = FakeAuthRepository();
  addTearDown(auth.dispose);
  final session = SessionCubit(
    auth: auth,
    members: FakeMemberRepository(Success(member)),
  );
  addTearDown(session.close);
  auth.emit(sara);

  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<ContentRepository>.value(value: harness.content),
        RepositoryProvider<CampaignRepository>.value(value: harness.campaigns),
        RepositoryProvider<TemplateRepository>.value(value: harness.templates),
      ],
      child: BlocProvider.value(
        value: session,
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: ComposePage(templateId: templateId)),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return harness;
}

final searchField = find.byWidgetPredicate(
  (widget) =>
      widget is TextField && widget.textInputAction == TextInputAction.search,
);

Finder field(String label) => find.widgetWithText(TextField, label);

Finder inDialog(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

Future<void> searchRecipe(WidgetTester tester, String query) async {
  await tester.tap(find.text('Recipe'));
  await tester.pumpAndSettle();
  await tester.enterText(searchField, query);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}

Future<void> writeMessage(WidgetTester tester) async {
  await tester.enterText(field('Title'), 'New this week');
  await tester.enterText(field('Message'), 'Try the fattah.');
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Home needs no choice and sends no data', (tester) async {
    await pumpCompose(tester);

    expect(find.text('When tapped, open'), findsOneWidget);
    await tester.tap(find.text('What the app receives'));
    await tester.pumpAndSettle();
    expect(
      find.text('No custom data, so the app opens its home screen.'),
      findsOneWidget,
    );
  });

  testWidgets('picking a recipe fills in both language ids', (tester) async {
    await pumpCompose(tester);

    await searchRecipe(tester, 'chicken');
    await tester.tap(find.text('Mexican Chicken Fattah'));
    await tester.pumpAndSettle();

    expect(find.text('ID 27795'), findsOneWidget);
    expect(find.text('فتة الدجاج المكسيكية'), findsOneWidget);
    expect(find.text('ID 27796'), findsOneWidget);

    await tester.tap(find.text('What the app receives'));
    await tester.pumpAndSettle();
    expect(find.text('recipeId_ar'), findsOneWidget);
    expect(find.text('27796'), findsOneWidget);
  });

  testWidgets('a missing Arabic version can be picked by hand', (tester) async {
    final harness = await pumpCompose(tester);
    harness.content.pairResult = const Success(ContentPair(en: fattahEn));

    await searchRecipe(tester, 'chicken');
    await tester.tap(find.text('Mexican Chicken Fattah'));
    await tester.pumpAndSettle();

    expect(find.textContaining('No Arabic version found'), findsOneWidget);
    expect(find.text('Find it in Arabic'), findsOneWidget);

    await tester.enterText(searchField, 'فتة');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(harness.content.searches.last.$2, ContentLanguage.ar);

    await tester.tap(find.text('فتة الدجاج المكسيكية'));
    await tester.pumpAndSettle();

    expect(find.textContaining('No Arabic version found'), findsNothing);
    expect(find.text('ID 27796'), findsOneWidget);
    expect(harness.content.pairs, hasLength(1));
  });

  testWidgets('"All recipes" hides the search', (tester) async {
    await pumpCompose(tester);

    await tester.tap(find.text('Recipe'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All recipes'));
    await tester.pumpAndSettle();

    expect(searchField, findsNothing);
  });

  testWidgets('the preview follows the title and message', (tester) async {
    await pumpCompose(tester);

    await writeMessage(tester);

    final preview = find.byType(NotificationPreview);
    expect(
      find.descendant(of: preview, matching: find.text('New this week')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: preview, matching: find.text('Try the fattah.')),
      findsOneWidget,
    );
  });

  testWidgets('sending an empty form lists what is missing', (tester) async {
    final harness = await pumpCompose(tester);

    await tester.tap(find.text('Send now'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.textContaining('Add a title.'), findsOneWidget);
    expect(find.textContaining('Write a message.'), findsOneWidget);
    expect(harness.campaigns.created, isEmpty);
  });

  testWidgets('send now: confirm, send once, then start over', (tester) async {
    final harness = await pumpCompose(tester);
    await writeMessage(tester);

    await tester.tap(find.text('Send now'));
    await tester.pumpAndSettle();
    expect(find.text('Send this notification now?'), findsOneWidget);
    expect(inDialog(dryRunNote), findsOneWidget);
    expect(inDialog(liveWarning), findsNothing);

    await tester.tap(inDialog('Send now'));
    await tester.pumpAndSettle();

    expect(harness.campaigns.created, hasLength(1));
    final draft = harness.campaigns.created.single;
    expect(draft.content.title, 'New this week');
    expect(draft.sendAt, isNull);
    expect(draft.audience, Audience.all);
    expect(find.text('Checked (test mode)'), findsOneWidget);

    await tester.tap(find.text('Write another'));
    await tester.pumpAndSettle();
    final title = tester.widget<TextField>(field('Title'));
    expect(title.controller!.text, isEmpty);
  });

  testWidgets('a live send warns that it reaches real phones', (tester) async {
    final harness = await pumpCompose(tester, member: sendingLive);
    await writeMessage(tester);
    expect(find.textContaining('Test mode'), findsNothing);

    await tester.tap(find.text('Send now'));
    await tester.pumpAndSettle();

    expect(inDialog(liveWarning), findsOneWidget);
    expect(inDialog(dryRunNote), findsNothing);

    await tester.tap(inDialog('Send now'));
    await tester.pumpAndSettle();
    expect(harness.campaigns.created, hasLength(1));
  });

  testWidgets('cancelling the confirmation sends nothing', (tester) async {
    final harness = await pumpCompose(tester);
    await writeMessage(tester);

    await tester.tap(find.text('Send now'));
    await tester.pumpAndSettle();
    await tester.tap(inDialog('Cancel'));
    await tester.pumpAndSettle();

    expect(harness.campaigns.created, isEmpty);
  });

  testWidgets('without the push key, sending is off and explained', (
    tester,
  ) async {
    final harness = await pumpCompose(tester, member: saraSender);
    await writeMessage(tester);

    expect(find.textContaining("Sending isn't set up"), findsOneWidget);
    await tester.tap(find.text('Send now'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(harness.campaigns.created, isEmpty);
  });

  testWidgets('a test send goes to debug builds by default', (tester) async {
    final harness = await pumpCompose(tester);
    await writeMessage(tester);

    await tester.tap(find.text('Send test'));
    await tester.pumpAndSettle();
    await tester.tap(inDialog('Send test'));
    await tester.pumpAndSettle();

    expect(harness.campaigns.tests, hasLength(1));
    expect(harness.campaigns.tests.single.token, isNull);
    expect(find.textContaining('test mode is on'), findsOneWidget);
  });

  testWidgets('opening a template fills the form', (tester) async {
    await pumpCompose(tester, templateId: template().id);

    final title = tester.widget<TextField>(field('Title'));
    expect(title.controller!.text, 'New this week');
    expect(find.text('ID 27795'), findsOneWidget);
    expect(find.text('Save template'), findsOneWidget);
  });
}
