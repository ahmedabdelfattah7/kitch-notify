import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/locale/language_store.dart';
import 'package:kitch_notify/core/locale/locale_cubit.dart';
import 'package:kitch_notify/core/widgets/language_toggle.dart';
import 'package:kitch_notify/features/home_layout/presentation/widgets/side_nav_item.dart';
import 'package:kitch_notify/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _host(Widget child) => MaterialApp(
  locale: const Locale('en'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('a side panel item can be activated and focused by a screen '
      'reader', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 240,
          child: SideNavItem(
            icon: Icons.send,
            label: 'Compose',
            selected: false,
            collapsed: false,
            onTap: () => taps++,
          ),
        ),
      ),
    );

    final item = find.semantics.byLabel('Compose');
    expect(item, findsOne);
    expect(
      item.evaluate().single,
      isSemantics(isButton: true, hasTapAction: true, isFocusable: true),
    );

    tester.semantics.tap(item);
    expect(taps, 1);
    semantics.dispose();
  });

  testWidgets('the language switch can be activated and focused by a screen '
      'reader', (tester) async {
    final semantics = tester.ensureSemantics();
    SharedPreferences.setMockInitialValues({});
    final cubit = LocaleCubit(
      SharedPreferencesLanguageStore(await SharedPreferences.getInstance()),
    );
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider.value(value: cubit, child: _host(const LanguageToggle())),
    );

    final arabic = find.semantics.byLabel('Arabic');
    expect(arabic, findsOne);
    expect(
      arabic.evaluate().single,
      isSemantics(isButton: true, hasTapAction: true, isFocusable: true),
    );

    tester.semantics.tap(arabic);
    await tester.pump();
    expect(cubit.state.languageCode, 'ar');
    semantics.dispose();
  });
}
