import 'package:flutter_riverpod/flutter_riverpod.dart';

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
