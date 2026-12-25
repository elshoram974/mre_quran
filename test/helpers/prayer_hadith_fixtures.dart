import 'dart:io';

import 'package:mre_quran/features/prayer_hadith/application/prayer_hadith_providers.dart';
import 'package:mre_quran/features/prayer_hadith/data/prayer_hadith_source.dart';
import 'package:mre_quran/features/prayer_hadith/domain/prayer_hadith.dart';

/// Reads the bundled list from the disk, in the test's own isolate: a widget
/// test does not wait for another one.
class DiskPrayerHadithSource extends PrayerHadithSource {
  @override
  Future<PrayerHadithBook> load() async => book();

  /// The bundled list, read and checked at once.
  static PrayerHadithBook book() => PrayerHadithSource.decode(
    File(PrayerHadithSource.assetPath).readAsBytesSync(),
  );
}

/// A list that cannot be read, as when the asset is missing.
class BrokenPrayerHadithSource extends PrayerHadithSource {
  @override
  Future<PrayerHadithBook> load() async =>
      throw const FormatException('The list is gone');
}

/// The Friday adhan's ayah without reading the Quran, whose asset does not
/// load under a widget test's clock.
final fakeFridayAyah = fridayAyahProvider.overrideWith((ref) => _ayah);

const PrayerHadith _ayah = PrayerHadith.fridayAyah('آية الجمعة');

/// The list as the planner has it, the faked ayah with it.
PrayerHadithBook plannedHadithBook() =>
    PrayerHadithBook(DiskPrayerHadithSource.book().hadiths, fridayAyah: _ayah);
