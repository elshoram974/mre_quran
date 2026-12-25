import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer_hadith/data/prayer_hadith_parser.dart';
import 'package:mre_quran/features/prayer_hadith/domain/prayer_hadith.dart';

void main() {
  final hadiths = PrayerHadithParser.parse(
    File('assets/prayer_hadith/prayer_hadith.ar.json').readAsStringSync(),
  ).hadiths;
  final book = PrayerHadithBook(
    hadiths,
    fridayAyah: const PrayerHadith.fridayAyah('words'),
  );
  final friday = DateTime(2027, 1, 1);

  test(
    'the ayah of Al-Jumu\'ah is at every Friday adhan, and nowhere else',
    () {
      for (var week = 0; week < 8; week++) {
        final day = DateTime(friday.year, friday.month, friday.day + week * 7);
        expect(
          book.shownAt(HadithOccasion.adhan, DailyPrayer.dhuhr, day)?.id,
          PrayerHadith.fridayAyahId,
        );
        for (final occasion in [HadithOccasion.before, HadithOccasion.after]) {
          expect(book.shownAt(occasion, DailyPrayer.dhuhr, day)?.ayah, isNull);
        }
        final thursday = DateTime(day.year, day.month, day.day - 1);
        for (final prayer in DailyPrayer.values) {
          expect(
            book.shownAt(HadithOccasion.adhan, prayer, thursday)?.ayah,
            isNull,
          );
        }
      }
      expect(book.byId(PrayerHadith.fridayAyahId)?.text, 'words');
    },
  );

  test('without the Quran\'s text Friday keeps its hadith', () {
    final without = PrayerHadithBook(hadiths);
    expect(
      without.shownAt(HadithOccasion.adhan, DailyPrayer.dhuhr, friday),
      isNotNull,
    );
  });

  test('missing Asr stays in its round', () {
    expect(
      book.of(HadithSlot.asr).map((h) => h.id),
      contains('asr-left-deeds-lost'),
    );
  });
}
