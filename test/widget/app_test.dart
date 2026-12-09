import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/app.dart';
import 'package:kitch_notify/core/di/service_locator.dart';
import 'package:kitch_notify/core/error/failure.dart';
import 'package:kitch_notify/core/locale/language_store.dart';
import 'package:kitch_notify/core/locale/locale_cubit.dart';
import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/core/router/app_router.dart';
import 'package:kitch_notify/features/session/domain/entities/auth_user.dart';
import 'package:kitch_notify/features/session/domain/repositories/auth_repository.dart';
import 'package:kitch_notify/features/session/presentation/cubit/session_cubit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/campaign_fakes.dart';
import '../helpers/content_fakes.dart';
import '../helpers/fakes.dart';

/// Pumps the whole app (real router and guard) over fake repositories, at a
/// desktop size, signed in as [user] (or signed out when null).
Future<FakeAuthRepository> pumpApp(
  WidgetTester tester, {
  required AuthUser? user,
  FakeMemberRepository? members,
  FakeCampaignRepository? campaigns,
}) async {
  tester.view
    ..physicalSize = const Size(1400, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final auth = FakeAuthRepository();
  addTearDown(auth.dispose);
  SharedPreferences.setMockInitialValues({});
  await sl.reset();
  sl.registerSingleton<AuthRepository>(auth);

  final session = SessionCubit(
    auth: auth,
    members: members ?? FakeMemberRepository(),
  );
  addTearDown(session.close);
  final locale = LocaleCubit(
    SharedPreferencesLanguageStore(await SharedPreferences.getInstance()),
  );

  await tester.pumpWidget(
    KitchNotifyApp(
      router: createAppRouter(session, environmentBadge: 'dev'),
      session: session,
      locale: locale,
      content: FakeContentRepository(),
      campaigns: campaigns ?? FakeCampaignRepository(),
      templates: FakeTemplateRepository(),
      team: FakeTeamRepository(),
    ),
  );
  auth.emit(user);
  await tester.pumpAndSettle();
  return auth;
}

void main() {
  testWidgets('signed out: shows the Google sign-in page', (tester) async {
    final auth = await pumpApp(tester, user: null);

    expect(find.text('Sign in'), findsOneWidget);
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(auth.signInCalls, 1);
  });

  testWidgets('a blocked popup shows a message', (tester) async {
    final auth = await pumpApp(tester, user: null);
    auth.signInResult = const FailureResult(Failure(FailureKind.popupBlocked));

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(find.textContaining('blocked the sign-in window'), findsOneWidget);
  });

  testWidgets('a sender sees the shell without the Team page', (tester) async {
    await pumpApp(tester, user: sara);

    expect(find.text('Hello, Sara'), findsOneWidget);
    expect(find.text('New notification'), findsWidgets);
    expect(find.text('Sent in the last 7 days'), findsOneWidget);
    expect(find.text('Sara Ali'), findsOneWidget);
    expect(find.text('Team'), findsNothing);
    expect(find.text('dev environment'), findsOneWidget);
  });

  testWidgets('an admin also sees the Team page', (tester) async {
    await pumpApp(
      tester,
      user: sara,
      members: FakeMemberRepository(const Success(saraAdmin)),
    );

    await tester.tap(find.text('Team'));
    await tester.pumpAndSettle();
    expect(find.text('Add someone'), findsOneWidget);
    expect(find.text('Sara Ali (you)'), findsOneWidget);
  });

  testWidgets('an account off the list can switch accounts', (tester) async {
    await pumpApp(tester, user: sara, members: FakeMemberRepository(notMember));

    expect(find.text('No access yet'), findsOneWidget);
    expect(find.textContaining('sara@gokitch.com'), findsOneWidget);

    await tester.tap(find.text('Use another account'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('switching to Arabic flips the layout to RTL', (tester) async {
    await pumpApp(tester, user: sara);

    await tester.tap(find.text('ع'));
    await tester.pumpAndSettle();

    expect(find.text('مرحبًا، Sara'), findsOneWidget);
    final direction = Directionality.of(
      tester.element(find.text('مرحبًا، Sara')),
    );
    expect(direction, TextDirection.rtl);
  });
}
