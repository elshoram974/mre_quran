import 'package:meta/meta.dart';

import 'dhikr.dart';

/// Icon names a manifest may use. Presentation maps each to a glyph.
enum AdhkarIcon {
  /// Morning.
  sunrise,

  /// Evening.
  sunset,

  /// Sleep.
  sleep,

  /// Waking.
  wake,

  /// Around the prayer.
  prayer,

  /// Home, clothing, and food.
  home,

  /// Worry, hardship, and illness.
  worry,

  /// Funerals and loss.
  janaza,

  /// Wind, rain, and the moon.
  weather,

  /// Manners and dealings with people.
  social,

  /// Travel and pilgrimage.
  travel,

  /// Praise and seeking forgiveness.
  virtue,

  /// Used when a manifest names an icon the app does not know.
  generic;

  /// Reads a manifest icon name, falling back to [generic].
  static AdhkarIcon parse(Object? name) => AdhkarIcon.values.firstWhere(
    (icon) => icon.name == name,
    orElse: () => generic,
  );
}

/// The part of the Tools tab a group belongs to.
///
/// The adhkar are the day's own: said every day at a set time or with a
/// daily act (morning and evening, sleep and waking, the prayer and the
/// mosque, the home, clothing and food, praise and forgiveness). The duas are
/// asked of Allah when a need or an occasion comes (hardship and illness,
/// loss, rain and wind, travel, dealings with people), with the duas of the
/// Quran and the comprehensive duas of the Prophet ﷺ.
enum AdhkarSection {
  /// The day's adhkar.
  adhkar,

  /// Duas for a need or an occasion.
  duas;

  /// Reads a manifest section name; a group that names none is [adhkar].
  static AdhkarSection parse(Object? name) => AdhkarSection.values.firstWhere(
    (section) => section.name == name,
    orElse: () => adhkar,
  );
}

/// A group of related collections, shown as a tile in its section.
@immutable
class AdhkarGroup {
  /// Creates a group.
  const AdhkarGroup({
    required this.id,
    required this.titles,
    this.icon = AdhkarIcon.generic,
    this.section = AdhkarSection.adhkar,
  });

  /// Stable id used in routes and in the manifest.
  final String id;

  /// Title per language code. Always has an Arabic entry.
  final Map<String, String> titles;

  /// Icon shown on the group card.
  final AdhkarIcon icon;

  /// The section the group is listed in.
  final AdhkarSection section;

  /// Title in [languageCode], or Arabic when that language has none.
  String title(String languageCode) => titles[languageCode] ?? titles['ar']!;

  @override
  bool operator ==(Object other) => other is AdhkarGroup && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// A named list of adhkar the person works through in one sitting.
@immutable
class AdhkarCollection {
  /// Creates a collection.
  const AdhkarCollection({
    required this.id,
    required this.titles,
    required this.icon,
    required this.entries,
    required this.group,
    this.sessionWindowMinutes,
    this.reminderMinutes,
  });

  /// Stable id used in routes, progress, and reminders. Never reuse one.
  final String id;

  /// Title per language code. Always has an Arabic entry.
  final Map<String, String> titles;

  /// Icon shown on the collection card.
  final AdhkarIcon icon;

  /// The adhkar, in reading order.
  final List<Dhikr> entries;

  /// The section it appears in.
  final AdhkarGroup group;

  /// For adhkar said once per prayer: how long after the last tap the counts
  /// are kept before the next prayer starts them again. Null means they last
  /// the whole day.
  final int? sessionWindowMinutes;

  /// Default reminder time as minutes after midnight, or null when the
  /// collection offers no reminder.
  final int? reminderMinutes;

  /// Title in [languageCode], or Arabic when that language has none.
  String title(String languageCode) => titles[languageCode] ?? titles['ar']!;

  /// The entries that must be finished to finish the collection after
  /// [afterPrayer]; see [Dhikr.isRequiredAfter].
  Iterable<Dhikr> requiredEntries({String? afterPrayer}) =>
      entries.where((entry) => entry.isRequiredAfter(afterPrayer));

  /// Total number of repeats needed to finish the collection after
  /// [afterPrayer].
  int requiredRepeats({String? afterPrayer}) =>
      requiredEntries(afterPrayer: afterPrayer)
          .fold(0, (sum, entry) => sum + entry.repeat);
}

/// Every collection the app ships, in display order.
@immutable
class AdhkarCatalog {
  /// Creates a catalog of [collections] in [groups].
  const AdhkarCatalog(this.collections, {this.groups = const []});

  /// The collections.
  final List<AdhkarCollection> collections;

  /// The groups, in display order. Only groups that hold a collection.
  final List<AdhkarGroup> groups;

  /// The collections of [group], in order.
  List<AdhkarCollection> collectionsIn(AdhkarGroup group) => [
    for (final collection in collections)
      if (collection.group == group) collection,
  ];

  /// The groups listed in [section], in display order.
  List<AdhkarGroup> groupsIn(AdhkarSection section) => [
    for (final group in groups)
      if (group.section == section) group,
  ];

  /// The group with [id], or null.
  AdhkarGroup? groupById(String id) {
    for (final group in groups) {
      if (group.id == id) return group;
    }
    return null;
  }

  /// The collection with [id], or null.
  AdhkarCollection? byId(String id) {
    for (final collection in collections) {
      if (collection.id == id) return collection;
    }
    return null;
  }
}

/// Picks the collection to offer first.
extension AdhkarSuggestion on AdhkarCatalog {
  /// The collection whose default reminder time is closest to [minutesNow]
  /// (minutes after midnight, wrapping at midnight), so the morning list leads
  /// in the morning and the evening list leads later in the day. Falls back to
  /// the first collection when none has a time. Null for an empty catalog.
  ///
  /// This is the rule when there are no prayer times; see
  /// [suggestedBetweenPrayers].
  AdhkarCollection? suggestedAt(int minutesNow) {
    AdhkarCollection? best;
    var bestDistance = 1 << 30;
    for (final collection in collections) {
      final distance = _distanceTo(collection, minutesNow);
      if (distance == null) continue;
      if (distance < bestDistance) {
        best = collection;
        bestDistance = distance;
      }
    }
    return best ?? (collections.isEmpty ? null : collections.first);
  }

  /// Minutes between [collection]'s reminder time and [minutesNow], round the
  /// clock; null when it has no time.
  static int? _distanceTo(AdhkarCollection collection, int minutesNow) {
    final at = collection.reminderMinutes;
    if (at == null) return null;
    final gap = (at - minutesNow).abs();
    return gap > 720 ? 1440 - gap : gap;
  }

  /// The lists to offer, best first: the one for this time of day (by the
  /// prayer times when [fajr], [dhuhr] and [isha] are all given, else by the
  /// hour), then the other timed lists, nearest in time first.
  List<AdhkarCollection> suggestionOrder({
    required DateTime now,
    DateTime? fajr,
    DateTime? dhuhr,
    DateTime? isha,
  }) {
    final minutes = now.hour * 60 + now.minute;
    final first = fajr != null && dhuhr != null && isha != null
        ? suggestedBetweenPrayers(
            now: now,
            fajr: fajr,
            dhuhr: dhuhr,
            isha: isha,
          )
        : suggestedAt(minutes);
    if (first == null) return const [];
    final rest =
        [
          for (final collection in collections)
            if (collection != first && collection.reminderMinutes != null)
              collection,
        ]..sort(
          (a, b) =>
              _distanceTo(a, minutes)!.compareTo(_distanceTo(b, minutes)!),
        );
    return [first, ...rest];
  }

  /// The list to offer now that skips the ones [isDone] says are finished
  /// for the current day or prayer: the morning list done at 09:00 moves the
  /// suggestion to the evening list. Null when every one is done.
  AdhkarCollection? suggestedOpen({
    required DateTime now,
    required bool Function(AdhkarCollection collection) isDone,
    DateTime? fajr,
    DateTime? dhuhr,
    DateTime? isha,
  }) {
    for (final collection in suggestionOrder(
      now: now,
      fajr: fajr,
      dhuhr: dhuhr,
      isha: isha,
    )) {
      if (!isDone(collection)) return collection;
    }
    return null;
  }

  /// The collection for the part of the day the prayer times put [now] in:
  /// the morning list from Fajr until Dhuhr (when the morning ends), the
  /// evening list from Dhuhr until Isha (its time is best after Asr, and some
  /// count it from noon, so it is the one coming next either way), and the
  /// sleep list from Isha until Fajr. A list the catalog lacks falls back to
  /// [suggestedAt].
  AdhkarCollection? suggestedBetweenPrayers({
    required DateTime now,
    required DateTime fajr,
    required DateTime dhuhr,
    required DateTime isha,
  }) {
    final id = now.isBefore(fajr) || !now.isBefore(isha)
        ? sleepId
        : now.isBefore(dhuhr)
        ? morningId
        : eveningId;
    return byId(id) ?? suggestedAt(now.hour * 60 + now.minute);
  }

  /// The id of the morning list.
  static const String morningId = 'morning';

  /// The id of the evening list.
  static const String eveningId = 'evening';

  /// The id of the list for going to sleep.
  static const String sleepId = 'sleep';
}
