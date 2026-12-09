import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the chosen app language between visits.
abstract interface class LanguageStore {
  String? read();
  Future<void> write(String languageCode);
}

/// [LanguageStore] in the browser's local storage. A language code is not
/// sensitive, so plain storage is fine here.
final class SharedPreferencesLanguageStore implements LanguageStore {
  const SharedPreferencesLanguageStore(this._prefs);

  final SharedPreferences _prefs;

  static const _key = 'app_language';

  @override
  String? read() => _prefs.getString(_key);

  @override
  Future<void> write(String languageCode) =>
      _prefs.setString(_key, languageCode);
}
