import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_text.dart';

/// Holds the selected UI language (persisted) and exposes the string table.
class LocaleProvider extends ChangeNotifier {
  LocaleProvider(this._prefs) {
    if (_prefs?.getString(_key) == 'ru') _lang = AppLang.ru;
  }

  static const String _key = 'buttercup.lang';
  final SharedPreferences? _prefs;

  AppLang _lang = AppLang.en;

  AppLang get lang => _lang;
  Locale get locale => Locale(_lang == AppLang.ru ? 'ru' : 'en');
  AppText get t => AppText(_lang);

  void setLang(AppLang lang) {
    if (_lang == lang) return;
    _lang = lang;
    _prefs?.setString(_key, lang.name);
    notifyListeners();
  }
}
