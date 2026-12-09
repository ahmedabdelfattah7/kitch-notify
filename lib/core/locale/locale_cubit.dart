import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'language_store.dart';

/// The app language (English or Arabic). Drives the theme font and RTL.
final class LocaleCubit extends Cubit<Locale> {
  LocaleCubit(this._store) : super(Locale(_supported(_store.read())));

  final LanguageStore _store;

  Future<void> setLanguage(String languageCode) async {
    final code = _supported(languageCode);
    if (state.languageCode == code) return;
    emit(Locale(code));
    await _store.write(code);
  }

  static String _supported(String? code) => code == 'ar' ? 'ar' : 'en';
}
