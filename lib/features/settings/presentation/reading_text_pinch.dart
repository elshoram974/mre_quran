import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_reading_scale.dart';
import '../../../core/widgets/pinch_zoom.dart';
import '../application/reading_font_scale_provider.dart';
import '../application/settings_provider.dart';
import '../domain/app_settings.dart';

/// Lets two fingers change the size of the words read under it: the adhkar
/// and the pages that explain something. The words are set again at each
/// size the fingers reach, and the size is kept for next time
/// ([readingFontScaleProvider], also set by its slider in the view settings);
/// nothing else on the screen changes.
class ReadingTextPinch extends ConsumerWidget {
  /// Creates the detector around [child], the words being read.
  ///
  /// When [scalesReadingText] is true, the explanatory text in [child]
  /// (`AppReadingText` and the reading blocks) is set at the chosen size
  /// through an [AppReadingScale]; leave it false for content that sizes its
  /// words from [readingFontScaleProvider] itself.
  const ReadingTextPinch({
    super.key,
    required this.child,
    this.scalesReadingText = false,
  });

  /// The words being read.
  final Widget child;

  /// Whether to set the explanatory text in [child] at the chosen size.
  final bool scalesReadingText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(readingFontScaleProvider.notifier);
    return PinchZoom(
      value: ref.watch(
        settingsProvider.select((value) => value.value?.adhkarFontScale ?? 1),
      ),
      min: AppSettings.minReaderFontScale,
      max: AppSettings.maxReaderFontScale,
      onChanging: notifier.preview,
      onChanged: notifier.keep,
      child: scalesReadingText
          ? AppReadingScale(
              scale: ref.watch(readingFontScaleProvider),
              child: child,
            )
          : child,
    );
  }
}
