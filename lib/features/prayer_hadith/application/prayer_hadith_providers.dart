import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../quran_text/application/quran_text_providers.dart';
import '../data/prayer_hadith_source.dart';
import '../domain/prayer_hadith.dart';

/// Where the list is read from. Tests override it.
final prayerHadithSourceProvider = Provider<PrayerHadithSource>(
  (ref) => PrayerHadithSource(),
);

/// The hadith of the prayer reminders, read once and checked by checksum.
///
/// A list that fails is not tried again by Riverpod's own retry: the prayer
/// plan waits for this, and would wait out the whole run of retries. The plan
/// is made without the hadith and made again at the next start.
final prayerHadithBookProvider = FutureProvider<PrayerHadithBook>(
  (ref) => ref.watch(prayerHadithSourceProvider).load(),
  retry: (_, _) => null,
);

/// The Friday adhan's ayah, its words from the verified Quran text. Apart from
/// the list, so only what shows the ayah waits for the Quran to be read.
final fridayAyahProvider = FutureProvider<PrayerHadith>((ref) async {
  final quran = await ref.watch(quranTextProvider.future);
  return PrayerHadith.fridayAyah(quran.uthmani(PrayerHadith.fridayAyahRef));
}, retry: (_, _) => null);
