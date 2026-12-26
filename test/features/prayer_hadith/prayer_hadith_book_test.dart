import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer_hadith/data/prayer_hadith_parser.dart';
import 'package:mre_quran/features/prayer_hadith/data/prayer_hadith_source.dart';
import 'package:mre_quran/features/prayer_hadith/domain/prayer_hadith.dart';

import '../../helpers/prayer_hadith_fixtures.dart';

void main() {
  late PrayerHadithBook book;

  setUpAll(() => book = DiskPrayerHadithSource.book());

  /// A day of the calendar, at an hour that is nowhere near midnight.
  DateTime day(int offset) => DateTime(2026, 12, 21 + offset, 13);

  group('the list', () {
    test('has between forty and seventy hadith, each with its own id', () {
      expect(book.hadiths.length, inInclusiveRange(40, 70));
      expect(
        book.hadiths.map((hadith) => hadith.id).toSet().length,
        book.hadiths.length,
      );
    });

    test('shows each hadith in the notice where it can be acted on, and '
        'still opens one that is in none', () {
      for (final id in PrayerHadithBook.notUrging) {
        expect(book.byId(id), isNotNull, reason: id);
      }
      for (final slot in HadithSlot.values) {
        expect(
          book.of(slot).length,
          greaterThanOrEqualTo(3),
          reason: slot.name,
        );
      }
      for (final (id, occasion) in [
        ('congregation-twenty-seven', HadithOccasion.adhan),
        ('say-as-the-muadhdhin-says', HadithOccasion.adhan),
        ('wudu-sins-leave', HadithOccasion.before),
        ('walk-one-step-lifts-one-step-erases', HadithOccasion.before),
        ('tasbih-after-prayer', HadithOccasion.after),
        ('pray-as-you-saw-me', null),
        ('two-rakahs-of-fajr-better-than-the-world', null),
      ]) {
        expect(book.byId(id)!.occasion, occasion, reason: id);
      }
      for (final occasion in HadithOccasion.values) {
        final shown = <String>{};
        for (var i = 0; i < 200; i++) {
          final ids = [
            for (final prayer in DailyPrayer.values)
              book.shownAt(occasion, prayer, day(i))!.id,
          ];
          expect(ids.toSet(), hasLength(ids.length), reason: '$occasion $i');
          shown.addAll(ids);
        }
        // Every one of the occasion's comes round, and no other.
        expect(shown, {
          for (final hadith in book.hadiths)
            if (hadith.occasion == occasion &&
                !(occasion == HadithOccasion.adhan &&
                    PrayerHadithBook.notUrging.contains(hadith.id)))
              hadith.id,
        }, reason: occasion.name);
      }
    });

    test('keeps the night prayer\'s for after Isha, and Friday\'s own for '
        'before the Friday prayer', () {
      for (var i = 0; i < 100; i++) {
        for (final prayer in DailyPrayer.values) {
          final after = book.shownAt(HadithOccasion.after, prayer, day(i))!;
          if (after.slot != null) expect(prayer, DailyPrayer.isha);
          final before = book.shownAt(HadithOccasion.before, prayer, day(i))!;
          expect(
            before.slot,
            HadithSlot.of(prayer, day(i)) == HadithSlot.jumuah
                ? HadithSlot.jumuah
                : null,
          );
        }
      }
    });

    test('shows each hadith only where it suits, with its narrator and '
        'where it is collected', () {
      for (final hadith in book.hadiths) {
        if (hadith.slot case final slot?) {
          expect(hadith.suits, contains(slot), reason: hadith.id);
        }
        expect(hadith.narratorAr, isNotEmpty);
        expect(hadith.narratorEn, isNotEmpty);
        expect(hadith.refs, isNotEmpty);
        expect(hadith.text.length, greaterThan(20));
      }
    });

    test('has hadith for the moments before and after a prayer', () {
      expect(
        book.hadiths.map((hadith) => hadith.moment).toSet(),
        HadithMoment.values.toSet(),
      );
    });

    test('is the two Sahihs alone', () {
      for (final hadith in book.hadiths) {
        expect(hadith.refs.length, lessThanOrEqualTo(2));
        expect(
          hadith.refs.map((ref) => ref.collection).toSet().length,
          hadith.refs.length,
          reason: hadith.id,
        );
      }
    });

    test('keeps the hadith the owner asked for: Isha in congregation, and '
        'wudu done well', () {
      final isha = book.byId('isha-in-congregation-half-the-night')!;
      expect(isha.slot, HadithSlot.isha);
      expect(isha.moment, HadithMoment.before);
      expect(isha.refs.single, const HadithRef(HadithCollection.muslim, 656));
      expect(book.byId('wudu-sins-leave'), isNotNull);
    });
  });

  group('which hadith a prayer has on a day', () {
    test('is the same each time it is asked, and does not depend on the '
        'time of day', () {
      for (final prayer in DailyPrayer.values) {
        for (var i = 0; i < 30; i++) {
          final noon = book.forPrayer(prayer, day(i));
          expect(
            book.forPrayer(prayer, DateTime(2026, 12, 21 + i, 0, 1)),
            noon,
          );
          expect(
            book.forPrayer(prayer, DateTime(2026, 12, 21 + i, 23, 59)),
            noon,
          );
          expect(book.forPrayer(prayer, day(i)), same(noon));
        }
      }
    });

    test('suits the prayer it is shown with', () {
      for (final prayer in DailyPrayer.values) {
        for (var i = 0; i < 400; i++) {
          final hadith = book.forPrayer(prayer, day(i))!;
          final slot = HadithSlot.of(prayer, day(i));
          expect(hadith.suits, contains(slot));
          expect(hadith.slot, slot);
        }
      }
    });

    test('has no hadith twice on one day, whichever prayers it suits', () {
      for (var i = 0; i < 800; i++) {
        final ids = [
          for (final prayer in DailyPrayer.values)
            book.forPrayer(prayer, day(i))!.id,
        ];
        expect(ids.toSet().length, ids.length, reason: 'day $i');
      }
    });

    test('goes through all of a prayer\'s hadith before one comes again', () {
      for (final slot in HadithSlot.values) {
        if (slot == HadithSlot.jumuah) continue;
        final prayer = DailyPrayer.values.firstWhere(
          (p) => p.name == (slot.name),
        );
        final size = book.of(slot).length;
        // Dhuhr has no Fridays in its round: count only the days it has.
        final days = [
          for (var i = 0; i < size * 6 + 14; i++)
            if (!(slot == HadithSlot.dhuhr &&
                day(i).weekday == DateTime.friday))
              day(i),
        ];
        final seen = [for (final d in days) book.forPrayer(prayer, d)!.id];
        for (var start = 0; start + size <= seen.length; start++) {
          expect(
            seen.sublist(start, start + size).toSet().length,
            size,
            reason: '${slot.name} from $start',
          );
        }
        // Every one of them comes, and in the order of the list.
        expect(seen.take(size).toSet(), book.of(slot).map((h) => h.id).toSet());
        expect(seen[size], seen[0]);
      }
    });

    test('shows Dhuhr\'s every hadith although its round is a week long and '
        'Fridays are left to the Friday prayer', () {
      final size = book.of(HadithSlot.dhuhr).length;
      final seen = <String>{};
      for (var i = 0; i < size * 3; i++) {
        seen.add(book.forPrayer(DailyPrayer.dhuhr, day(i))!.id);
      }
      // Fridays are in these days, and are the Friday prayer's.
      expect(
        seen.difference(book.of(HadithSlot.dhuhr).map((h) => h.id).toSet()),
        everyElement(
          predicate<String>((id) => book.byId(id)!.slot == HadithSlot.jumuah),
        ),
      );
      expect(
        book.of(HadithSlot.dhuhr).map((h) => h.id).toSet().difference(seen),
        isEmpty,
      );
    });

    test(
      'gives the Friday prayer its own hadith, a different one each week',
      () {
        final fridays = [
          for (var i = 0; i < 70; i++)
            if (day(i).weekday == DateTime.friday) day(i),
        ];
        final size = book.of(HadithSlot.jumuah).length;
        final ids = [
          for (final friday in fridays)
            book.forPrayer(DailyPrayer.dhuhr, friday)!.id,
        ];
        for (final id in ids) {
          expect(book.byId(id)!.slot, HadithSlot.jumuah);
        }
        for (var start = 0; start + size <= ids.length; start++) {
          expect(ids.sublist(start, start + size).toSet().length, size);
        }
        // The other six days are not Fridays, whatever the hour.
        for (var i = 0; i < 14; i++) {
          if (day(i).weekday == DateTime.friday) continue;
          expect(
            book.forPrayer(DailyPrayer.dhuhr, day(i))!.slot,
            HadithSlot.dhuhr,
          );
        }
      },
    );

    test('counts days on the calendar, so the day the clocks change is one '
        'day like the rest', () {
      // Egypt's summer time began on 2026-04-24 (a Friday) at midnight, and
      // ended on 2026-10-30: a day is never read as 23 or 25 hours.
      for (final start in [DateTime(2026, 4, 23), DateTime(2026, 10, 29)]) {
        for (var i = 0; i < 3; i++) {
          final today = DateTime(start.year, start.month, start.day + i);
          final tomorrow = DateTime(start.year, start.month, start.day + i + 1);
          expect(
            PrayerHadithBook.dayNumber(tomorrow) -
                PrayerHadithBook.dayNumber(today),
            1,
          );
        }
      }
      expect(PrayerHadithBook.dayNumber(DateTime(1970)), 0);
      expect(PrayerHadithBook.dayNumber(DateTime(1970, 1, 2)), 1);
    });
  });

  group('the file', () {
    Uint8List bytes() => File(PrayerHadithSource.assetPath).readAsBytesSync();

    test('is refused when a byte of it changed', () {
      final changed = Uint8List.fromList(bytes())..[100] ^= 1;
      expect(
        () => PrayerHadithSource.decode(changed),
        throwsA(isA<PrayerHadithIntegrityException>()),
      );
    });

    test('is refused when a hadith is shown where it does not suit', () {
      final json = jsonDecode(utf8.decode(bytes())) as Map<String, Object?>;
      final list = (json['hadiths']! as List<Object?>)
          .cast<Map<String, Object?>>();
      final hadith = list.firstWhere((h) => h['slot'] == 'asr');
      hadith['prayers'] = ['fajr'];
      expect(
        () => PrayerHadithParser.parse(jsonEncode(json)),
        throwsFormatException,
      );
    });

    test('is refused when an id comes twice or a reference is not one', () {
      final json = jsonDecode(utf8.decode(bytes())) as Map<String, Object?>;
      final list = (json['hadiths']! as List<Object?>)
          .cast<Map<String, Object?>>();
      final twice = {...list.first};
      expect(
        () => PrayerHadithParser.parse(
          jsonEncode({
            'schema': 1,
            'hadiths': [list.first, twice],
          }),
        ),
        throwsFormatException,
      );
      final bad = {
        ...list.first,
        'refs': [
          {'book': 'tirmidhi', 'number': 1},
        ],
      };
      expect(
        () => PrayerHadithParser.parse(
          jsonEncode({
            'schema': 1,
            'hadiths': [bad],
          }),
        ),
        throwsFormatException,
      );
    });
  });
}
