import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/time/clock_text.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../../settings/application/digits_provider.dart';
import '../domain/own_clip.dart';
import '../domain/video_background.dart';
import '../domain/video_sound.dart';

/// Which ayahs a video is of, as «سورة الرعد · ١٢–١٣», or both ends by name
/// when they are of two surahs.
String videoRangeText(
  BuildContext context,
  WidgetRef ref,
  QuranMetadata metadata,
  AyahRange range,
) {
  final l10n = context.l10n;
  final digits = ref.watch(digitsFormatterProvider);
  String name(AyahRef ayah) =>
      metadata.surah(ayah.surah).nameIn(l10n.localeName);
  final AyahRange(:start, :end) = range;
  if (!range.isOneSurah) {
    return '${name(start)} ${digits(start.ayah)} – '
        '${name(end)} ${digits(end.ayah)}';
  }
  return l10n.videoCaption(
    name(start),
    range.isSingle
        ? digits(start.ayah)
        : '${digits(start.ayah)}–${digits(end.ayah)}',
  );
}

/// [length] as a clock, in the person's digits.
String videoClock(WidgetRef ref, Duration length) =>
    ref.watch(displayDigitsFormatterProvider)(clockText(length));

/// The names of what a video is made of.
extension VideoWords on BuildContext {
  /// What [clip], the [number]th of the person's own, is called.
  String clipName(OwnClip clip, int number) => clip.isImage
      ? l10n.videoClipPicture('$number')
      : l10n.videoClipFilm('$number');

  /// The name of [section].
  String sectionName(VideoSection section) => l10n.videoSection(section.name);

  /// The name of [sound].
  String soundName(VideoSound sound) => l10n.videoSound(sound.name);
}
