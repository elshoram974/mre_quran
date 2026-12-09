import 'package:meta/meta.dart';

/// One ayah recording of one reciter, always numbered in Hafs numbering.
@immutable
class AyahClip {
  /// Creates a clip reference.
  const AyahClip({
    required this.reciterId,
    required this.surah,
    required this.ayah,
  });

  /// The [Reciter.id] that recites it.
  final String reciterId;

  /// Surah number, 1-114.
  final int surah;

  /// Ayah number in Hafs numbering.
  final int ayah;

  static final RegExp _fileName = RegExp(r'^(\d{3})(\d{3})\.mp3$');

  /// The everyayah file name, `SSSAAA.mp3`.
  String get fileName =>
      '${surah.toString().padLeft(3, '0')}${ayah.toString().padLeft(3, '0')}.mp3';

  /// Parses [fileName] for [reciterId], or null when it is not `SSSAAA.mp3`.
  static AyahClip? parseFileName(String reciterId, String fileName) {
    final RegExpMatch? m = _fileName.firstMatch(fileName);
    if (m == null) return null;
    return AyahClip(
      reciterId: reciterId,
      surah: int.parse(m.group(1)!),
      ayah: int.parse(m.group(2)!),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AyahClip &&
      other.reciterId == reciterId &&
      other.surah == surah &&
      other.ayah == ayah;

  @override
  int get hashCode => Object.hash(reciterId, surah, ayah);

  @override
  String toString() => 'AyahClip($reciterId $surah:$ayah)';
}
