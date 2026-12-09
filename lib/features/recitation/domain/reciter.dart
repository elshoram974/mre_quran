import 'package:meta/meta.dart';

/// A reciter whose per-ayah audio is hosted on everyayah.com.
@immutable
class Reciter {
  /// Creates a reciter.
  const Reciter({
    required this.id,
    required this.qiraaId,
    required this.names,
    required this.folder,
    required this.kbps,
    this.basmalaFile,
  });

  /// Stable identifier, for example `alafasy`.
  final String id;

  /// The [Qiraa.id] this reciter recites.
  final String qiraaId;

  /// Display names keyed by language code (`ar`, `en`).
  final Map<String, String> names;

  /// The everyayah folder, for example `Alafasy_128kbps`.
  final String folder;

  /// Bit rate of the files in kilobits per second.
  final int kbps;

  /// File under [folder] holding the basmala spoken at a surah start, or null
  /// when the reciter has none.
  final String? basmalaFile;

  /// The name in [languageCode], falling back to Arabic.
  String name(String languageCode) => names[languageCode] ?? names['ar']!;

  @override
  bool operator ==(Object other) => other is Reciter && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Reciter($id)';
}
