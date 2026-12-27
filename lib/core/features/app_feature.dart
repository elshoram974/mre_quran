import 'package:meta/meta.dart';

/// A part of the app that Remote Config's `enabled_features` list turns on
/// (D-133). The Mushaf reader, its index and the settings are not here: they
/// can never be turned off.
enum AppFeature {
  /// The Listen tab.
  listen('listen'),

  /// Listening from the reader: the ayah's «listen» and the reader's player.
  readerListening('reader_listening'),

  /// Recitation playlists.
  playlists('playlists', needs: listen),

  /// Downloading recitations to the phone.
  recitationDownloads('recitation_downloads', needs: listen),

  /// The player for the car.
  carMode('car_mode', needs: listen),

  /// The children's lessons: Al-Fatiha and Juz Amma after a teacher.
  teaching('quran_teaching', needs: listen),

  /// The forty hadith of an-Nawawi: reading, learning, a hadith each day.
  arbaeen('arbaeen'),

  /// The tasbih: a counter with targets, laps and the day's totals.
  tasbih('tasbih'),

  /// The recitation's sleep timer.
  sleepTimer('sleep_timer'),

  /// Searching the Quran's text.
  quranSearch('quran_search'),

  /// Bookmarking ayahs.
  bookmarks('bookmarks'),

  /// Copying and sharing ayahs.
  ayahSharing('ayah_sharing'),

  /// Making videos of recited ayahs.
  ayahVideo('ayah_video', needs: ayahSharing),

  /// The tafsir of an ayah.
  tafsir('tafsir'),

  /// The occasions of revelation.
  asbab('asbab'),

  /// Downloading the printed Mushaf's pages.
  offlineMushaf('offline_mushaf'),

  /// The prayer guide.
  prayerGuide('prayer_guide'),

  /// The adhkar.
  adhkar('adhkar'),

  /// The duas.
  duas('duas'),

  /// The nearest mosques and their map.
  mosques('mosques'),

  /// Reporting a missing mosque or its details to OpenStreetMap.
  mosqueReports('mosque_reports', needs: mosques),

  /// The Qibla compass.
  qibla('qibla'),

  /// The prayer times tab, with its notifications.
  prayerTimes('prayer_times'),

  /// The adhan's sound.
  adhan('adhan', needs: prayerTimes),

  /// Alarms before or after a prayer.
  prayerAlarms('prayer_alarms', needs: prayerTimes),

  /// A hadith about the prayer, inside the notice at the prayer's time.
  prayerHadith('prayer_hadith', needs: prayerTimes),

  /// Reminders: the person's own, the adhkar's and the weekly ones.
  reminders('reminders'),

  /// Reminders of the sunnah fasts.
  fastingReminders('fasting_reminders', needs: reminders),

  /// The home-screen widgets' page and what the app sends them.
  homeWidgets('home_widgets'),

  /// The shortcuts on a long press of the app's icon.
  appShortcuts('app_shortcuts'),

  /// Sharing the app.
  shareApp('share_app'),

  /// The «Licences and sources» entry in the settings.
  licences('licences');

  const AppFeature(this.id, {this.needs});

  /// Its name in the list.
  final String id;

  /// The feature it cannot work without.
  final AppFeature? needs;

  /// The feature named [id], or null for a name this build does not know.
  static AppFeature? byId(String id) {
    for (final feature in values) {
      if (feature.id == id) return feature;
    }
    return null;
  }
}

/// Which features are on: all of them, unless a list restricts them.
@immutable
class Features {
  /// Creates the set; null turns everything on.
  const Features([this.listed]);

  /// The features listed, or null for no restriction.
  final Set<AppFeature>? listed;

  /// Everything on: the app's default.
  static const Features all = Features();

  /// Whether [feature], and what it needs, is on.
  bool has(AppFeature feature) =>
      (listed?.contains(feature) ?? true) &&
      (feature.needs == null || has(feature.needs!));

  /// Whether any of [features] is on.
  bool any(Iterable<AppFeature> features) => features.any(has);

  /// Whether anything may be recited.
  bool get recites => has(AppFeature.listen) || has(AppFeature.readerListening);

  /// The features named in [names]; no restriction unless it names at least
  /// one this build knows, so a wrong list never empties the app.
  static Features of(Iterable<Object?> names) {
    final known = {
      for (final name in names)
        if (name is String) ?AppFeature.byId(name.trim()),
    };
    return known.isEmpty ? all : Features(known);
  }

  @override
  bool operator ==(Object other) =>
      other is Features &&
      (listed == null
          ? other.listed == null
          : other.listed != null &&
                other.listed!.length == listed!.length &&
                other.listed!.containsAll(listed!));

  @override
  int get hashCode => listed == null ? 0 : Object.hashAllUnordered(listed!);
}
