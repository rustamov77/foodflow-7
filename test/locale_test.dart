import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:food_flow/l10n/app_text.dart';
import 'package:food_flow/providers/locale_provider.dart';

void main() {
  test('defaults to English', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final provider = LocaleProvider(prefs);
    expect(provider.lang, AppLang.en);
    expect(provider.locale.languageCode, 'en');
    expect(provider.t.navHome, 'Home');
  });

  test('setLang switches language and persists across sessions', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final first = LocaleProvider(prefs);
    first.setLang(AppLang.ru);
    expect(first.locale.languageCode, 'ru');
    expect(first.t.navHome, 'Главная');
    expect(first.t.signIn, 'Войти');

    // A fresh provider reads the saved language.
    final second = LocaleProvider(prefs);
    expect(second.lang, AppLang.ru);
  });
}
