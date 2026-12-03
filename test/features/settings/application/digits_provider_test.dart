import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/settings/application/digits_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';

void main() {
  _languageDigits();
  test('western digits also convert localized Arabic date digits', () {
    expect(formatDisplayDigits('١٨ / ۰۹', arabic: false), '18 / 09');
  });
  test('formats every visible digit, including time and decimal values', () {
    expect(
      formatDisplayDigits('12:05 · -30.50', arabic: true),
      '١٢:٠٥ · -٣٠.٥٠',
    );
    expect(
      formatDisplayDigits('12:05 · -30.50', arabic: false),
      '12:05 · -30.50',
    );
  });
}

void _languageDigits() {
  group('digits follow the language they are written in', () {
    test('Arabic uses the setting; English is always Western', () {
      const arabicOn = AppSettings();
      expect(arabicOn.arabicDigitsIn('ar'), isTrue);
      expect(arabicOn.arabicDigitsIn('en'), isFalse);
      const arabicOff = AppSettings(useArabicDigits: false);
      expect(arabicOff.arabicDigitsIn('ar'), isFalse);
    });

    test('the widgets take their own language, not the app\'s', () {
      const englishWidgets = AppSettings(widgetLocaleCode: 'en');
      expect(englishWidgets.appArabicDigits, isTrue);
      expect(englishWidgets.widgetArabicDigits, isFalse);
      const arabicWidgets = AppSettings(
        localeCode: 'en',
        widgetLocaleCode: 'ar',
      );
      expect(arabicWidgets.appArabicDigits, isFalse);
      expect(arabicWidgets.widgetArabicDigits, isTrue);
      const followApp = AppSettings(localeCode: 'en');
      expect(followApp.widgetArabicDigits, isFalse);
    });
  });
}
