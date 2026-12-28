/// Paths of the bundled files that more than one place names.
///
/// Each path must match an entry under `flutter: assets:` in `pubspec.yaml`.
abstract final class AppAssets {
  /// The app's own icon, the one its launcher shows, scaled to 192 px from
  /// `app_assets/icon/mushafi-icon-1024.png`. Shown by `AppIcon`.
  static const String appIcon = 'assets/brand/app_icon.webp';

  /// The licence of the Amiri Quran font.
  static const String amiriQuranLicense = 'assets/fonts/amiri_quran/OFL.txt';

  /// The licences of the fonts a person writes with on an ayah video, by the
  /// font's name.
  static const Map<String, String> videoFontLicenses = {
    'Cairo': 'assets/fonts/video/OFL_cairo.txt',
    'Amiri': 'assets/fonts/video/OFL_amiri.txt',
    'Reem Kufi': 'assets/fonts/video/OFL_reem_kufi.txt',
    'Aref Ruqaa': 'assets/fonts/video/OFL_aref_ruqaa.txt',
    'Lalezar': 'assets/fonts/video/OFL_lalezar.txt',
    'Marhey': 'assets/fonts/video/OFL_marhey.txt',
    'El Messiri': 'assets/fonts/video/OFL_el_messiri.txt',
    'Rakkas': 'assets/fonts/video/OFL_rakkas.txt',
    'Lateef': 'assets/fonts/video/OFL_lateef.txt',
  };

  /// The licence of the adhkar database.
  static const String adhkarLicense = 'assets/adhkar/LICENSE.seen-arabic.txt';

  /// The folder of the other readings' verse texts.
  static const String riwayatFolder = 'assets/quran/riwayat';

  /// The folder of the page manifests, one per Mushaf.
  static const String svgManifestFolder = 'assets/quran/svg';

  /// Verse text of Shu'bah's reading.
  static const String shubahText = '$riwayatFolder/shubah_kfqc.txt';

  /// Verse text of Warsh's reading.
  static const String warshText = '$riwayatFolder/warsh_kfqc.txt';

  /// Verse text of Qalun's reading.
  static const String qalonText = '$riwayatFolder/qalon_kfqc.txt';

  /// Verse text of Al-Duri's reading.
  static const String douriText = '$riwayatFolder/douri_kfqc.txt';

  /// The page manifest of the Mushaf with edition id [id].
  static String svgManifest(String id) =>
      '$svgManifestFolder/${id.replaceAll('-', '_')}_manifest.json';

  /// Where each file lies inside the archives of the Mushaf with edition id
  /// [id] (`tool/build_svg_index.py`).
  static String svgIndex(String id) =>
      '$svgManifestFolder/${id.replaceAll('-', '_')}_index.json';

  /// The folder of the ayah start times of the reciters whose recordings are
  /// one for each surah, a file `<reciter id>.txt` for each.
  static const String surahTimingsFolder = 'assets/recitation/timings';

  /// The ayah start times of the reciter with id [reciterId].
  static String surahTimings(String reciterId) =>
      '$surahTimingsFolder/$reciterId.txt';

  /// The folder of the bundled recording lengths, a file `<reciter id>.bin`
  /// for each reciter measured (`tool/build_audio_durations.py`).
  static const String audioDurationsFolder = 'assets/recitation/durations';

  /// The recording lengths of the reciter with id [reciterId].
  static String audioDurations(String reciterId) =>
      '$audioDurationsFolder/$reciterId.bin';

  /// When each word is said in the recordings of the reciter with id
  /// [reciterId] (`tool/build_word_timings.py`).
  static String wordTimings(String reciterId) =>
      'assets/recitation/words/$reciterId.bin';

  /// The backgrounds of the ayah videos
  /// (`tool/build_ayah_video_backgrounds.py`).
  static const String videoBackgrounds = 'assets/ayah_video/backgrounds.json';

  /// A still of the background with id [id].
  static String videoStill(String id) => 'assets/ayah_video/stills/$id.webp';

  /// The background with id [id], where the app ships it.
  static String videoLoop(String id) => 'assets/ayah_video/loops/$id.mp4';

  /// The sound of nature named [id], for under a recitation.
  static String videoSound(String id) => 'assets/ayah_video/sounds/$id.m4a';

  /// The privacy policy as hosted at `AppConfig.privacyPolicy`, bundled so it
  /// can be read, and agreed to, with no network.
  static const String privacyPolicy = 'assets/legal/privacy.html';
}
