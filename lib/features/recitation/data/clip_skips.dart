import '../domain/clip_skip.dart';

/// The stretches of recordings that are stepped over, by recording.
///
/// Only what was measured is here, and only where the sound is another ayah's.
/// A recording that has nothing to skip has no entry.
abstract final class ClipSkips {
  /// The stretches to step over in the file of [reciterId] for [surah]:[ayah]
  /// (Hafs numbering, as the file is named); empty for nearly every file.
  static List<ClipSkip> of(String reciterId, int surah, int ayah) =>
      _byFile['$reciterId/$surah/$ayah'] ?? const <ClipSkip>[];

  /// `Minshawy_Teacher_128kbps/002255.mp3` is the sheikh's phrase (0.49 to
  /// 9.35 s), then the children saying the end of 2:254, «والكافرون هم الظالمون»
  /// (10.05 to 14.99 s), then the children repeating the sheikh's phrase
  /// (15.85 to 24.6 s). The end of 2:254 is not Ayat al-Kursi; its own file
  /// stops at the sheikh's last phrase. The stretch starts and ends inside the
  /// silence on either side of it (measured with ffmpeg `silencedetect`).
  static const Map<String, List<ClipSkip>> _byFile = {
    'minshawi-teacher/2/255': [
      ClipSkip(Duration(milliseconds: 9600), Duration(milliseconds: 15400)),
    ],
  };
}
