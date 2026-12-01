import '../../quran_index/domain/quran_metadata.dart';
import '../domain/ayah_texts.dart';

/// A reading's text as read from its file: its ayahs, and the basmala that
/// opens its surahs.
typedef RiwayaText = ({Map<AyahRef, RiwayaAyah> ayahs, String basmala});

/// Reads a reading's text file, as `tool/build_riwaya_text.py` writes it (see
/// `docs/QURAN_SOURCES.md`, section 15): a first line `basmala|text`, then
/// one ayah per line, `surah|ayah|page|text|mark`.
abstract final class RiwayaTextParser {
  static const String _basmalaKey = 'basmala|';

  /// The ayahs and basmala of [source]. Throws [FormatException] on a broken
  /// line.
  static RiwayaText parse(String source) {
    final lines = source.split('\n');
    final first = lines.first;
    if (!first.startsWith(_basmalaKey) || first.length == _basmalaKey.length) {
      throw FormatException('No basmala line', first);
    }
    final ayahs = <AyahRef, RiwayaAyah>{};
    for (final line in lines.skip(1)) {
      if (line.isEmpty) continue;
      final parts = line.split('|');
      if (parts.length != 5) {
        throw FormatException('Broken ayah line', line);
      }
      final surah = int.tryParse(parts[0]);
      final ayah = int.tryParse(parts[1]);
      final page = int.tryParse(parts[2]);
      if (surah == null || ayah == null || page == null || parts[3].isEmpty) {
        throw FormatException('Broken ayah line', line);
      }
      ayahs[AyahRef(surah, ayah)] = (
        text: parts[3],
        mark: parts[4],
        page: page,
      );
    }
    if (ayahs.isEmpty) throw const FormatException('No ayahs');
    return (ayahs: ayahs, basmala: first.substring(_basmalaKey.length));
  }
}
