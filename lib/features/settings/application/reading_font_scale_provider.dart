import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'settings_provider.dart';

/// The size of the words the person reads, relative to the default: the
/// adhkar and every page that explains something (their evidence, a tafsir,
/// the occasions of revelation, the prayer guide). It is the one kept in the
/// settings (`AppSettings.adhkarFontScale`), and, while two fingers are still
/// pinching, the one they have reached. Only those words follow it, and
/// nothing else in the app.
final readingFontScaleProvider = NotifierProvider<ReadingFontScale, double>(
  ReadingFontScale.new,
);

/// Owns [readingFontScaleProvider].
class ReadingFontScale extends Notifier<double> {
  @override
  double build() => ref.watch(
    settingsProvider.select((value) => value.value?.adhkarFontScale ?? 1),
  );

  /// Shows [scale] while the fingers are still moving, keeping nothing.
  void preview(double scale) => state = scale;

  /// Keeps [scale] in the settings, for the next time the words are read.
  void keep(double scale) {
    state = scale;
    final settings = ref.read(settingsProvider).value;
    if (settings == null) return;
    unawaited(
      ref
          .read(settingsProvider.notifier)
          .save(settings.copyWith(adhkarFontScale: scale)),
    );
  }
}
