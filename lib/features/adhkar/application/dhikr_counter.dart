import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/haptics/haptics.dart';
import '../../../core/sounds/count_sounds.dart';
import '../domain/adhkar_collection.dart';
import '../domain/dhikr.dart';
import 'adhkar_providers.dart';

/// What one tap on a counter did.
enum CountOutcome {
  /// Nothing: the dhikr was already done.
  ignored,

  /// One more repeat.
  counted,

  /// The last repeat of this dhikr.
  finishedDhikr,

  /// The last repeat of the last dhikr the list waits for: the whole list is
  /// done.
  finishedList,
}

/// Counts one repeat of [entry] and gives the feedback for it.
///
/// The feeling comes the moment the finger lands, before anything is saved: a
/// light tick for a repeat, a firmer pulse when the dhikr is done and the next
/// is due, a double pulse when the whole list is done, each with its sound
/// when counting sounds are on. Both the list page and the steps sheet count
/// through here, so they behave alike.
Future<CountOutcome> countDhikr(
  WidgetRef ref,
  AdhkarCollection collection,
  Dhikr entry,
) async {
  final count = ref.read(dhikrCountProvider((collection, entry)));
  if (count >= entry.repeat) return CountOutcome.ignored;
  final finishes = count + 1 >= entry.repeat;
  // Only the last dhikr the list waits for ends it: one said after another
  // prayer, or one the list does not wait for, never does.
  final after = ref.read(afterPrayerProvider);
  final lastOne =
      finishes &&
      entry.isRequiredAfter(after) &&
      collection
          .requiredEntries(afterPrayer: after)
          .every(
            (other) =>
                other == entry ||
                ref.read(dhikrCountProvider((collection, other))) >=
                    other.repeat,
          );
  final outcome = lastOne
      ? CountOutcome.finishedList
      : finishes
      ? CountOutcome.finishedDhikr
      : CountOutcome.counted;
  unawaited(switch (outcome) {
    CountOutcome.finishedList => Haptics.celebrate(),
    CountOutcome.finishedDhikr => Haptics.step(),
    _ => Haptics.tick(),
  });
  unawaited(switch (outcome) {
    CountOutcome.finishedList => CountSounds.done(),
    CountOutcome.finishedDhikr => CountSounds.step(),
    _ => CountSounds.tick(),
  });
  await ref.read(adhkarProgressProvider.notifier).increment(collection, entry);
  return outcome;
}
