import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/locale/language_store.dart';
import 'package:kitch_notify/core/locale/locale_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('defaults to English', () async {
    SharedPreferences.setMockInitialValues({});
    final cubit = LocaleCubit(
      SharedPreferencesLanguageStore(await SharedPreferences.getInstance()),
    );
    expect(cubit.state.languageCode, 'en');
  });

  test('remembers Arabic across restarts', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await LocaleCubit(SharedPreferencesLanguageStore(prefs)).setLanguage('ar');
    expect(
      LocaleCubit(SharedPreferencesLanguageStore(prefs)).state.languageCode,
      'ar',
    );
  });

  test('ignores unsupported languages', () async {
    SharedPreferences.setMockInitialValues({'app_language': 'fr'});
    final cubit = LocaleCubit(
      SharedPreferencesLanguageStore(await SharedPreferences.getInstance()),
    );
    expect(cubit.state.languageCode, 'en');
  });
}
