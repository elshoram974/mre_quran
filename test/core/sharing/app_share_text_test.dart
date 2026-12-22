import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/config/store_links.dart';
import 'package:mre_quran/core/sharing/app_share_text.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

const _play = StoreLink('Google Play', 'https://play.google.com/store/apps/x');
const _apple = StoreLink('App Store', 'https://apps.apple.com/app/x');

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('the footer names the app and gives one line for each store', () {
    expect(
      appShareFooter(ar, const [_play, _apple]),
      'حمّل تطبيق مصحفي:\n'
      'Google Play: https://play.google.com/store/apps/x\n'
      'App Store: https://apps.apple.com/app/x',
    );
    expect(
      appShareFooter(en, const [_apple]),
      'Get Mushafi:\nApp Store: https://apps.apple.com/app/x',
    );
  });

  test('with no store there is no footer, not even a name', () {
    expect(appShareFooter(ar, const []), isNull);
    expect(appShareText(ar, const []), isNull);
  });

  test('sharing the app says what it is, then where to get it', () {
    final text = appShareText(ar, const [_play])!;
    expect(text, startsWith('أنصحك بتطبيق مصحفي'));
    expect(text, endsWith('Google Play: https://play.google.com/store/apps/x'));
    expect(text, contains('\n\nحمّل تطبيق مصحفي:'));
  });

  group('appShareMessage: the one place a share gets its footer', () {
    test(
      'the body, a blank line, then the footer, every line from the right',
      () {
        final message = appShareMessage(ar, const [_play, _apple], 'نص');
        expect(
          message,
          'نص\n'
          '\u200F\n'
          '\u200Fحمّل تطبيق مصحفي:\n'
          '\u200FGoogle Play: https://play.google.com/store/apps/x\n'
          '\u200FApp Store: https://apps.apple.com/app/x',
        );
      },
    );

    test('in English the footer is not forced to the right', () {
      final message = appShareMessage(
        en,
        const [_apple],
        'Text',
        rightToLeft: false,
      );
      expect(
        message,
        'Text\n\nGet Mushafi:\nApp Store: https://apps.apple.com/app/x',
      );
    });

    test('with no store the body goes out as it is', () {
      expect(appShareMessage(ar, const [], 'نص'), 'نص');
    });

    test('a change of wording or of stores is made in one place: the footer '
        'is exactly appShareFooter', () {
      final footer = appShareFooter(ar, const [_play])!;
      expect(
        appShareMessage(ar, const [_play], 'x').replaceAll('\u200F', ''),
        'x\n\n$footer',
      );
    });
  });
}
