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

/// A reciter whose recordings are one MP3 for each surah, with the time at
/// which each ayah begins in it (D-180).
///
/// The times are in the count of the reciter's own reading, which is the count
/// of the reading's Mushaf, so an ayah of the Mushaf is one stretch of the
/// recording, with no Hafs ayah numbered in between.
@immutable
class SurahRecording {
  /// Describes the timings of the reciter, kept in the bundled text file
  /// `AppAssets.surahTimings(reciter id)` as a line `surah|ayah|startMs` for
  /// every ayah.
  const SurahRecording({
    required this.timingsSha256,
    this.folder,
    this.kbps,
    this.surahKbps = const <int, int>{},
    this.opensWithBasmala = false,
    this.hosted = const <int, HostedSurah>{},
    this.mirrored = false,
  });

  /// SHA-256 of that file, checked before it is used.
  final String timingsSha256;

  /// The folder of the recordings on mp3quran.net, when [Reciter.folder] is
  /// that of their files for each ayah, which then stand in when the surah's
  /// recording cannot be had (D-258). Null when [Reciter.folder] is this one.
  final String? folder;

  /// Bit rate of the recordings, when it is not [Reciter.kbps].
  final int? kbps;

  /// The surahs encoded at another bit rate than the rest, with their rate.
  final Map<int, int> surahKbps;

  /// Whether what the recording says before a surah's first ayah, its
  /// basmala, is heard when the surah is opened (D-257).
  final bool opensWithBasmala;

  /// The surahs whose file the app serves itself, by surah number.
  final Map<int, HostedSurah> hosted;

  /// Whether every file has a second copy of the app's own (D-260), for a
  /// reciter with no files for each ayah.
  final bool mirrored;

  @override
  bool operator ==(Object other) =>
      other is SurahRecording && other.timingsSha256 == timingsSha256;

  @override
  int get hashCode => timingsSha256.hashCode;
}

/// A surah file the app serves from its own media host in place of the
/// source's, which changes its bit rate so a time in it can only be guessed:
/// the same sound at one bit rate, the same timings (D-188).
@immutable
class HostedSurah {
  /// Describes the hosted copy.
  const HostedSurah({required this.kbps, required this.sha256});

  /// Its bit rate.
  final int kbps;

  /// SHA-256 of the file.
  final String sha256;
}

/// A reciter whose audio is hosted as one MP3 for each ayah on everyayah.com,
/// or, with a [recording], as one MP3 for each surah on mp3quran.net. Some
/// have both, the files for each ayah standing in for the surah's (D-258).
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
    this.basmalaInFirstAyah = false,
    this.basmalaAddedLater = false,
    this.mirrors = const <ClipMirror>[],
    this.recording,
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

  /// The folder of the recordings on their host: EveryAyah's, for example
  /// `Alafasy_128kbps`, or mp3quran.net's, for example `ali-hudhaifi/r2`,
  /// when the [recording] names no folder of its own.
  final String folder;

  /// Bit rate of the files in kilobits per second.
  final int kbps;

  /// File under [folder] holding the basmala spoken at a surah start, or null
  /// when the reciter has none.
  final String? basmalaFile;

  /// Whether the basmala is said inside each surah's first file. It is then
  /// played from that file, up to where it ends ([OpeningBasmalas]), and the
  /// ayah from there, so it is a step of its own as with other reciters.
  final bool basmalaInFirstAyah;

  /// Whether [basmalaFile] was given to this reciter after surahs of theirs
  /// could be downloaded without it.
  final bool basmalaAddedLater;

  /// Whether a surah can open with a basmala of its own.
  bool get hasBasmalaRecording =>
      basmalaFile != null ||
      basmalaInFirstAyah ||
      (recording?.opensWithBasmala ?? false);

  /// Where else the recordings are, in the order to ask. Empty when no other
  /// host was found to carry them.
  final List<ClipMirror> mirrors;

  /// Set when the recordings are one for each surah (D-180): where each ayah
  /// begins in them. Null for one recording for each ayah.
  final SurahRecording? recording;

  /// Whether the recordings are one for each surah.
  bool get isSurahRecording => recording != null;

  /// Whether there is a recording for each ayah: [folder] holds them.
  bool get hasAyahClips => recording == null || recording!.folder != null;

  /// The name in [languageCode], falling back to Arabic.
  String name(String languageCode) => names[languageCode] ?? names['ar']!;

  /// The bit rate of the file of [surah].
  int kbpsOf(int surah) =>
      recording?.hosted[surah]?.kbps ??
      recording?.surahKbps[surah] ??
      recording?.kbps ??
      kbps;

  @override
  bool operator ==(Object other) => other is Reciter && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Reciter($id)';
}
