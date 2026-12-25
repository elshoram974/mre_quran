import '../../../core/features/app_feature.dart';

/// The features the Tools tab opens besides its sections: pages of their
/// own, each found by the tab's search by its name and the words people use
/// for it.
enum ToolsFeature {
  /// The mosques nearest the person, with the way to each.
  mosques(AppFeature.mosques),

  /// The compass to the Qibla.
  qibla(AppFeature.qibla),

  /// The alarms before or after a prayer.
  prayerAlarms(AppFeature.prayerAlarms),

  /// The prayer times of each day of a Hijri month.
  prayerCalendar(AppFeature.prayerTimes),

  /// The occasions of the Hijri year, counted down to.
  occasions(AppFeature.reminders),

  /// The tasbih: a counter with targets, laps and the day's totals.
  tasbih(AppFeature.tasbih),

  /// The children's lessons: Al-Fatiha and Juz Amma after a teacher.
  teaching(AppFeature.teaching),

  /// The forty hadith of an-Nawawi.
  arbaeen(AppFeature.arbaeen),

  /// The Listen tab: the Quran recited, by surah, ayah or passage.
  listen(AppFeature.listen);

  const ToolsFeature(this.appFeature);

  /// Those that have a tile in the grid above the tab's fold: the tasbih, the
  /// lessons and the forty hadith.
  static const List<ToolsFeature> tiled = [tasbih, teaching, arbaeen];

  /// Those listed under the tab's fold, which are all the others.
  static final List<ToolsFeature> folded = List<ToolsFeature>.unmodifiable(
    values.where((feature) => !tiled.contains(feature)),
  );

  /// What turns it on or off.
  final AppFeature appFeature;
}
