import 'package:meta/meta.dart';

/// Another host of a reciter's very recordings, asked when everyayah.com
/// cannot give them. Only hosts checked to carry the same files are listed
/// (D-135).
sealed class ClipMirror {
  const ClipMirror();
}

/// QuranicAudio's copy of EveryAyah: the same folders and file names.
final class QuranicAudioMirror extends ClipMirror {
  /// Creates the mirror.
  const QuranicAudioMirror();
}

/// Islamic Network's CDN (alquran.cloud), which numbers the ayahs 1 to 6236.
final class IslamicNetworkMirror extends ClipMirror {
  /// Creates the mirror of [edition].
  const IslamicNetworkMirror(this.edition);

  /// The CDN's name of the reciter, for example `ar.alafasy`.
  final String edition;
}

/// How a sheikh recites a recording: the several recordings of one sheikh
/// differ in this.
enum ReciterStyle {
  /// Steady and plain, the way most listen to the Quran.
  murattal,

  /// Slow and melodious, with the voice drawn out.
  mujawwad,

  /// A teacher's recitation with a silence after each part for a child to
  /// repeat in.
  muallim,

  /// A teacher's recitation with children repeating each part after the
  /// sheikh.
  muallimChildren,
}

/// A sheikh whose recordings are offered, in one reading. He may have more
/// than one recording ([ReciterStyle]); each is a [Reciter].
@immutable
class Sheikh {
  /// Creates a sheikh.
  const Sheikh({required this.id, required this.qiraaId, required this.names});

  /// Stable identifier, for example `husary`.
  final String id;

  /// The [Qiraa.id] he recites.
  final String qiraaId;

  /// Display names keyed by language code (`ar`, `en`).
  final Map<String, String> names;

  /// The name in [languageCode], falling back to Arabic.
  String name(String languageCode) => names[languageCode] ?? names['ar']!;

  @override
  bool operator ==(Object other) => other is Sheikh && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Sheikh($id)';
}

/// A reciter whose per-ayah audio is hosted on everyayah.com.
@immutable
class Reciter {
  /// Creates a reciter.
  const Reciter({
    required this.id,
    required this.sheikhId,
    required this.qiraaId,
    required this.names,
    required this.folder,
    required this.kbps,
    this.style = ReciterStyle.murattal,
    this.basmalaFile,
    this.mirrors = const <ClipMirror>[],
  });

  /// Stable identifier, for example `alafasy`.
  final String id;

  /// The [Sheikh.id] who recites it.
  final String sheikhId;

  /// How the sheikh recites it.
  final ReciterStyle style;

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

  /// Where else the recordings are, in the order to ask. Empty when no other
  /// host was found to carry them.
  final List<ClipMirror> mirrors;

  /// The name in [languageCode], falling back to Arabic.
  String name(String languageCode) => names[languageCode] ?? names['ar']!;

  @override
  bool operator ==(Object other) => other is Reciter && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Reciter($id)';
}
