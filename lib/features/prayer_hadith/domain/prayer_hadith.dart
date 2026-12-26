import 'package:meta/meta.dart';

import '../../prayer/domain/prayer_times.dart';
import '../../quran_index/domain/quran_metadata.dart';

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

/// The notice a hadith is shown in: each where it can be acted on (D-213).
enum HadithOccasion {
  /// The reminder before a prayer: wudu and going to the mosque.
  before,

  /// The notice at the adhan.
  adhan,

  /// The reminder after a prayer: the dhikr, and sitting after it.
  after,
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
    required this.occasion,
    this.ayah,
  });

  /// The Friday adhan's ayah (Al-Jumu'ah 9), which calls to the prayer itself
  /// and so is shown there before any hadith (D-247). [text] is its words as
  /// the app's verified Quran holds them; it has no narrator and no refs.
  const PrayerHadith.fridayAyah(this.text)
    : id = fridayAyahId,
      ayah = fridayAyahRef,
      narratorAr = '',
      narratorEn = '',
      refs = const [],
      suits = const {HadithSlot.jumuah},
      moment = HadithMoment.before,
      slot = HadithSlot.jumuah,
      occasion = HadithOccasion.adhan;

  /// The [id] of [PrayerHadith.fridayAyah].
  static const String fridayAyahId = 'ayah-62-9';

  /// Which ayah that is.
  static const AyahRef fridayAyahRef = AyahRef(62, 9);

  /// The ayah these words are, or null for a hadith.
  final AyahRef? ayah;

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

  /// The one prayer whose round it is in, one of [suits]: at the adhan each
  /// has its own; before and after, only the Friday prayer and Isha do, and
  /// null is in the round the five share.
  final HadithSlot? slot;

  /// The notice it is shown in; null for one that is in none, kept so a
  /// notice already on a phone still opens it (D-212).
  final HadithOccasion? occasion;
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
  PrayerHadithBook(this.hadiths, {this.fridayAyah})
    : _pools = {
        for (final slot in HadithSlot.values)
          slot: [
            for (final hadith in hadiths)
              if (hadith.occasion == HadithOccasion.adhan &&
                  hadith.slot == slot &&
                  !notUrging.contains(hadith.id))
                hadith,
          ],
      };

  /// Adhan hadith no longer shown, as they do not urge to the prayer itself
  /// (what to say at the call, the voluntary prayers beside it): the owner
  /// asks that what is shown urges to it (D-247). [byId] still finds them, for
  /// a notice already on a phone.
  static const Set<String> notUrging = {
    'say-as-the-muadhdhin-says',
    'dua-after-the-adhan',
    'blessings-and-wasila',
    'between-the-two-calls',
    'ten-rakahs-ibn-umar-kept',
    'fajr-sunnah-kept-most',
    'dhuhr-four-before-never-left',
    'twelve-rakahs-a-house-in-paradise',
  };

  /// Shown at every Friday adhan in place of a hadith; null when the Quran's
  /// text could not be read.
  final PrayerHadith? fridayAyah;

  /// Every hadith, in the order they come round.
  final List<PrayerHadith> hadiths;

  final Map<HadithSlot, List<PrayerHadith>> _pools;

  /// The hadith whose id is [id], or null.
  PrayerHadith? byId(String id) {
    if (id == fridayAyah?.id) return fridayAyah;
    for (final hadith in hadiths) {
      if (hadith.id == id) return hadith;
    }
    return null;
  }

  /// The hadith shown at [slot]'s adhan, in the order they come round.
  List<PrayerHadith> of(HadithSlot slot) => _pools[slot]!;

  /// The hadith shown at the adhan of [prayer] on [day] (a calendar day,
  /// whatever its time), or null when the prayer has none.
  PrayerHadith? forPrayer(DailyPrayer prayer, DateTime day) {
    final slot = HadithSlot.of(prayer, day);
    final pool = _pools[slot]!;
    if (pool.isEmpty) return null;
    return pool[_turn(slot, dayNumber(day)) % pool.length];
  }

  /// The hadith of [occasion] for [prayer] on [day], or null.
  PrayerHadith? shownAt(
    HadithOccasion occasion,
    DailyPrayer prayer,
    DateTime day,
  ) => switch (occasion) {
    HadithOccasion.adhan =>
      HadithSlot.of(prayer, day) == HadithSlot.jumuah && fridayAyah != null
          ? fridayAyah
          : forPrayer(prayer, day),
    HadithOccasion.before => _around(occasion, prayer, day),
    HadithOccasion.after => _around(occasion, prayer, day),
  };

  /// Before or after a prayer the five share one round, but for the two that
  /// have their own: the Friday prayer before it, and Isha after it, the
  /// night prayer's.
  PrayerHadith? _around(
    HadithOccasion occasion,
    DailyPrayer prayer,
    DateTime day,
  ) {
    final own = HadithSlot.of(prayer, day);
    List<PrayerHadith> from(HadithSlot? slot) => [
      for (final hadith in hadiths)
        if (hadith.occasion == occasion && hadith.slot == slot) hadith,
    ];
    final days = dayNumber(day);
    final theirs = from(own);
    if (theirs.isNotEmpty) return theirs[_turn(own, days) % theirs.length];
    final pool = from(null);
    if (pool.isEmpty) return null;
    // Before a prayer the round steps five places a day, so it goes through
    // them all; after it there are about as many as prayers, so one a day.
    final step = occasion == HadithOccasion.before
        ? DailyPrayer.values.length
        : 1;
    return pool[(days * step + prayer.index) % pool.length];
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
