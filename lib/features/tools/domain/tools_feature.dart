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

  /// The children's lessons: Al-Fatiha and Juz Amma after a teacher.
  teaching(AppFeature.teaching),

  /// The Listen tab: the Quran recited, by surah, ayah or passage.
  listen(AppFeature.listen);

  const ToolsFeature(this.appFeature);

  /// Those listed under the tab's fold; the lessons have a tile in the grid
  /// above it.
  static final List<ToolsFeature> folded = List<ToolsFeature>.unmodifiable(
    values.where((feature) => feature != teaching),
  );

  /// What turns it on or off.
  final AppFeature appFeature;
}
