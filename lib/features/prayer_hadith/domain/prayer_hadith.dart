import 'package:meta/meta.dart';

import '../../prayer/domain/prayer_times.dart';

/// When, around its prayer, a hadith suits being read.
enum HadithMoment {
  /// Before the prayer: wudu, setting out for the mosque, the call to prayer.
  before,

  /// After the prayer.
  after,
}

/// The prayer a hadith is shown at: one of the five, or the Friday prayer,
/// which has hadith of its own and takes the place of Dhuhr on a Friday.
enum HadithSlot {
  /// The dawn prayer.
  fajr,

  /// The midday prayer on any day but Friday.
  dhuhr,

  /// The afternoon prayer.
  asr,

  /// The sunset prayer.
  maghrib,

  /// The night prayer.
  isha,

  /// The Friday prayer.
  jumuah;

  /// The slot of [prayer] on [day]: Dhuhr on a Friday is the Friday prayer.
  static HadithSlot of(DailyPrayer prayer, DateTime day) =>
      prayer.isJumuahOn(day) ? jumuah : values.byName(prayer.name);

  /// The slot named [name], or null for a name this build does not know.
  static HadithSlot? tryParse(Object? name) {
    for (final slot in values) {
      if (slot.name == name) return slot;
    }
    return null;
  }
}

/// The collections the hadith are taken from: the two Sahihs, so no one has
/// to ask how sound a hadith is.
enum HadithCollection {
  /// Sahih al-Bukhari, numbered as in Fath al-Bari.
  bukhari,

  /// Sahih Muslim, numbered as printed (Fuad Abd al-Baqi).
  muslim,
}

/// Where a hadith is collected: a collection and a number.
@immutable
class HadithRef {
  /// Creates a reference.
  const HadithRef(this.collection, this.number);

  /// The collection.
  final HadithCollection collection;

  /// The number in it.
  final int number;

  @override
  bool operator ==(Object other) =>
      other is HadithRef &&
      other.collection == collection &&
      other.number == number;

  @override
  int get hashCode => Object.hash(collection, number);
}

/// One hadith the prayer reminders show (`docs/PRAYER_HADITH_SOURCES.md`).
@immutable
class PrayerHadith {
  /// Creates a hadith.
  const PrayerHadith({
    required this.id,
    required this.text,
    required this.narratorAr,
    required this.narratorEn,
    required this.refs,
    required this.suits,
    required this.moment,
    required this.slot,
  });

  /// A name that stays the same between versions of the list.
  final String id;

  /// Its words, as the edition holds them, with their tashkeel.
  final String text;

  /// Who narrated it, as an Arabic reader says it.
  final String narratorAr;

  /// Who narrated it, in Latin letters.
  final String narratorEn;

  /// Where it is collected: first where its words are read from.
  final List<HadithRef> refs;

  /// The prayers it suits.
  final Set<HadithSlot> suits;

  /// When it suits being read.
  final HadithMoment moment;

  /// The prayer it is shown at, one of [suits]; null for one that is in no
  /// prayer's round, kept so a notice already on a phone still opens it
  /// (D-212).
  final HadithSlot? slot;
}

/// The hadith the prayer reminders choose from, and how they choose.
///
/// Each prayer has hadith of its own: one that suits several prayers is given
/// to one of them (by the builder, `slot`), so no hadith comes twice on a day.
/// A prayer goes through its hadith one a day, in the list's order, and
/// starts again only after the last: the day's number counts them, so the
/// choice is the same every time it is asked, from any phone, and does not
/// depend on when a plan was made.
@immutable
class PrayerHadithBook {
  /// Creates the book. The order of [hadiths] is the order they come round.
  PrayerHadithBook(this.hadiths)
    : _pools = {
        for (final slot in HadithSlot.values)
          slot: [
            for (final hadith in hadiths)
              if (hadith.slot == slot) hadith,
          ],
      };

  /// Every hadith, in the order they come round.
  final List<PrayerHadith> hadiths;

  final Map<HadithSlot, List<PrayerHadith>> _pools;

  /// The hadith whose id is [id], or null.
  PrayerHadith? byId(String id) {
    for (final hadith in hadiths) {
      if (hadith.id == id) return hadith;
    }
    return null;
  }

  /// The hadith shown at [slot], in the order they come round.
  List<PrayerHadith> of(HadithSlot slot) => _pools[slot]!;

  /// The hadith shown with [prayer] on [day] (a calendar day, whatever its
  /// time), or null when the prayer has none.
  PrayerHadith? forPrayer(DailyPrayer prayer, DateTime day) {
    final slot = HadithSlot.of(prayer, day);
    final pool = _pools[slot]!;
    if (pool.isEmpty) return null;
    return pool[_turn(slot, dayNumber(day)) % pool.length];
  }

  /// How many days since 1970-01-01, counted on the calendar.
  static int dayNumber(DateTime day) => DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).difference(DateTime.utc(1970)).inDays;

  /// Which turn of [slot]'s round [days] is. Fridays do not count for Dhuhr,
  /// which has no day to give them: a round of seven would otherwise meet
  /// every Friday on the same hadith and never show it. The Friday prayer
  /// goes by the weeks.
  static int _turn(HadithSlot slot, int days) {
    // 1970-01-01 was a Thursday: the Fridays are the days numbered 1, 8, 15...
    final fridays = _floorDiv(days + 5, 7);
    return switch (slot) {
      HadithSlot.jumuah => _floorDiv(days - 1, 7),
      HadithSlot.dhuhr => days - fridays,
      _ => days,
    };
  }

  static int _floorDiv(int value, int by) => (value - (value % by)) ~/ by;
}
