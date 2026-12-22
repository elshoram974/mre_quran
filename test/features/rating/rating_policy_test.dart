import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/remote_config/rating_prompt_config.dart';
import 'package:mre_quran/features/rating/application/store_rating.dart';
import 'package:mre_quran/core/remote_config/remote_values.dart';
import 'package:mre_quran/features/rating/domain/rating_state.dart';

void main() {
  const config = RatingPromptConfig();
  const today = '2026-12-21';

  group('when the card is due', () {
    test(
      'not before the app has been opened enough, then at the tenth open',
      () {
        expect(
          RatingPolicy.isDue(const RatingState(opens: 9), config, today),
          isFalse,
        );
        expect(
          RatingPolicy.isDue(const RatingState(opens: 10), config, today),
          isTrue,
        );
      },
    );

    test('never when it is switched off, rated, or asked never', () {
      const opened = RatingState(opens: 50);
      expect(
        RatingPolicy.isDue(
          opened,
          const RatingPromptConfig(enabled: false),
          today,
        ),
        isFalse,
      );
      expect(
        RatingPolicy.isDue(opened.copyWith(rated: true), config, today),
        isFalse,
      );
      expect(
        RatingPolicy.isDue(opened.copyWith(never: true), config, today),
        isFalse,
      );
    });

    test('after a showing it waits the days, counted on the calendar', () {
      final shown = const RatingState(
        opens: 20,
        shown: 1,
      ).copyWith(lastShown: '2026-12-07');
      expect(RatingPolicy.isDue(shown, config, '2026-12-20'), isFalse);
      expect(RatingPolicy.isDue(shown, config, '2026-12-21'), isTrue);
      // Across the end of October's clock change a day is still a day.
      final autumn = const RatingState(
        opens: 20,
        shown: 1,
      ).copyWith(lastShown: '2026-10-11');
      expect(RatingPolicy.isDue(autumn, config, '2026-10-24'), isFalse);
      expect(RatingPolicy.isDue(autumn, config, '2026-10-25'), isTrue);
    });

    test('it stops for good after the most it may be shown', () {
      final state = const RatingState(
        opens: 99,
        shown: 3,
      ).copyWith(lastShown: '2020-01-01');
      expect(RatingPolicy.isDue(state, config, today), isFalse);
      expect(
        RatingPolicy.isDue(
          state,
          const RatingPromptConfig(maxPrompts: 4),
          today,
        ),
        isTrue,
      );
    });

    test('a clock set back past the last showing waits from the new date, '
        'not until the old one', () {
      final state = const RatingState(
        opens: 20,
        shown: 1,
      ).copyWith(lastShown: '2027-06-01');
      expect(RatingPolicy.isDue(state, config, today), isFalse);
      final steadied = state.steadiedAt(today);
      expect(steadied.lastShown, today);
      expect(RatingPolicy.isDue(steadied, config, '2027-01-04'), isTrue);
      // A date in the past is left as it is.
      expect(state.steadiedAt('2027-07-01'), same(state));
    });
  });

  group('what is kept', () {
    test('it reads back as written, and damage gives the default', () {
      const state = RatingState(
        opens: 12,
        shown: 2,
        lastShown: '2026-12-01',
        never: true,
      );
      expect(RatingState.fromJson(state.toJson()), state);
      expect(RatingState.fromJson('x'), const RatingState());
      expect(
        RatingState.fromJson({'opens': -1, 'last_shown': 'soon'}),
        const RatingState(),
      );
    });
  });

  group('the settings read from Remote Config', () {
    test('a missing, broken or out-of-range value keeps the default', () {
      expect(RatingPromptConfig.fromJson(null), const RatingPromptConfig());
      expect(RatingPromptConfig.fromJson('on'), const RatingPromptConfig());
      expect(
        RatingPromptConfig.fromJson({
          'enabled': 'yes',
          'after_opens': 0,
          'snooze_days': 100000,
          'max_prompts': 'many',
        }),
        const RatingPromptConfig(),
      );
    });

    test('good values are taken one by one', () {
      expect(
        RatingPromptConfig.fromJson({
          'enabled': false,
          'after_opens': 5,
          'snooze_days': 30,
          'max_prompts': 2,
        }),
        const RatingPromptConfig(
          enabled: false,
          afterOpens: 5,
          snoozeDays: 30,
          maxPrompts: 2,
        ),
      );
      expect(
        RatingPromptConfig.fromJson({'after_opens': 5}),
        const RatingPromptConfig(afterOpens: 5),
      );
    });
  });

  group('where the rating goes, by the store the app came from', () {
    test('Google Play opens its own app first, then the page', () {
      expect(
        ratingUris(
          AppStore.google,
          'https://play.google.com/store/apps/details?id=net.mrecode.mre_quran',
        ).map((uri) => '$uri'),
        [
          'market://details?id=net.mrecode.mre_quran',
          'https://play.google.com/store/apps/details?id=net.mrecode.mre_quran',
        ],
      );
    });

    test('the App Store opens the review sheet, keeping the page as it is', () {
      expect(
        ratingUris(
          AppStore.apple,
          'https://apps.apple.com/app/id6845454966',
        ).single.toString(),
        'https://apps.apple.com/app/id6845454966?action=write-review',
      );
      expect(
        ratingUris(
          AppStore.apple,
          'https://apps.apple.com/app/id1?l=ar',
        ).single.queryParameters,
        {'l': 'ar', 'action': 'write-review'},
      );
    });

    test('AppGallery opens its page, and no page gives nothing', () {
      expect(
        ratingUris(
          AppStore.huawei,
          'https://appgallery.huawei.com/app/C120233613',
        ).map((uri) => '$uri'),
        ['https://appgallery.huawei.com/app/C120233613'],
      );
      for (final store in AppStore.values) {
        expect(ratingUris(store, ''), isEmpty);
        expect(ratingUris(store, 'not an address'), isEmpty);
      }
    });
  });
}
