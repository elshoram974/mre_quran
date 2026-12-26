import '../../../core/config/app_config.dart';
import '../domain/ayah_clip.dart';
import '../domain/recitation_item.dart';
import '../domain/reciter.dart';
import 'reciters_catalogue.dart';
import 'repaired_clips.dart';

/// Where [clip] of [reciter] is on the server.
Uri ayahClipUri(Reciter reciter, AyahClip clip) {
  final base = RepairedClips.has(reciter, clip)
      ? AppConfig.repairedClipBase
      : AppConfig.recitationBase;
  return Uri.parse('$base${reciter.folder}/${clip.fileName}');
}

/// Where the recording of the whole of [surah] by [reciter], whose recordings
/// are one for each surah, is on the server: the app's own media host for a
/// surah it serves itself.
Uri surahRecordingUri(Reciter reciter, int surah) {
  final base = reciter.recording?.hosted.containsKey(surah) ?? false
      ? AppConfig.hostedRecordingBase
      : AppConfig.surahRecordingBase;
  final folder = reciter.recording?.folder ?? reciter.folder;
  return Uri.parse('$base$folder/${surah.toString().padLeft(3, '0')}.mp3');
}

/// The second address of the surah recording at [url] (D-260), or null when
/// it has none.
Uri? surahMirrorUri(Uri url) {
  final address = url.toString();
  if (!address.startsWith(AppConfig.surahRecordingBase)) return null;
  final path = address.substring(AppConfig.surahRecordingBase.length);
  final slash = path.lastIndexOf('/');
  if (slash < 0) return null;
  final folder = path.substring(0, slash);
  for (final reciter in RecitersCatalogue.all) {
    final recording = reciter.recording;
    if (recording == null || !recording.mirrored) continue;
    if ((recording.folder ?? reciter.folder) != folder) continue;
    return Uri.parse(
      '${AppConfig.recitationMirrorBase}'
      'recitations-${folder.replaceAll('/', '-')}${path.substring(slash)}',
    );
  }
  return null;
}

/// Where the basmala of [reciter] is on the server. Throws [StateError] when
/// the reciter has none.
Uri basmalaClipUri(Reciter reciter) {
  final file = reciter.basmalaFile;
  if (file == null) throw StateError('${reciter.id} has no basmala file');
  return Uri.parse('${AppConfig.recitationBase}${reciter.folder}/$file');
}

/// Where [item] is on the server: its ayah, or with [basmala] the basmala
/// that opens it; for a reciter whose recordings are one for each surah, the
/// recording of its surah.
Uri recitationItemUri(RecitationItem item, {bool basmala = false}) {
  if (item.reciter.isSurahRecording) {
    return surahRecordingUri(item.reciter, item.surah);
  }
  return ayahItemUri(item, basmala: basmala);
}

/// Where the file of [item]'s own ayah, or of its basmala, is, for a reciter
/// who has one for each ayah ([Reciter.hasAyahClips]).
Uri ayahItemUri(RecitationItem item, {bool basmala = false}) =>
    basmala && !item.reciter.basmalaInFirstAyah
    ? basmalaClipUri(item.reciter)
    : ayahClipUri(item.reciter, item.clip);

/// Every address of the recording at [url]: [url] itself, then the same
/// reciter's mirrors, or, for a file the app serves, the other address of its
/// media host. Just [url] when it is neither.
List<Uri> clipUriCandidates(Uri url) {
  final address = url.toString();
  if (address.startsWith(AppConfig.mediaBase)) {
    return AppConfig.mediaCandidates(url);
  }
  for (final reciter in RecitersCatalogue.all) {
    final folder = '${AppConfig.recitationBase}${reciter.folder}/';
    if (!address.startsWith(folder)) continue;
    final name = address.substring(folder.length);
    // A mirror has no basmala file of its own: the reciter's Al-Fatiha 1 is
    // the same words in the same voice.
    final clip = AyahClip.parseFileName(
      reciter.id,
      name == reciter.basmalaFile && !name.startsWith('0')
          ? '001001.mp3'
          : name,
    );
    if (clip == null) break;
    return [
      url,
      for (final mirror in reciter.mirrors)
        Uri.parse(switch (mirror) {
          QuranicAudioMirror() =>
            '${AppConfig.quranicAudioBase}${reciter.folder}/${clip.fileName}',
          IslamicNetworkMirror(:final edition) =>
            '${AppConfig.islamicNetworkAudioBase}${reciter.kbps}/$edition/'
                '${ayahNumberInMushaf(clip.surah, clip.ayah)}.mp3',
        }),
    ];
  }
  return [url];
}

/// The ayah's number counted from the start of the Mushaf, 1 to 6236, in
/// Hafs numbering.
int ayahNumberInMushaf(int surah, int ayah) => _surahStarts[surah - 1] + ayah;

/// How many ayahs come before each surah, as in `assets/quran/quran-data.xml`
/// (a test holds the two together).
const List<int> _surahStarts = <int>[
  0,
  7,
  293,
  493,
  669,
  789,
  954,
  1160,
  1235,
  1364,
  1473,
  1596,
  1707,
  1750,
  1802,
  1901,
  2029,
  2140,
  2250,
  2348,
  2483,
  2595,
  2673,
  2791,
  2855,
  2932,
  3159,
  3252,
  3340,
  3409,
  3469,
  3503,
  3533,
  3606,
  3660,
  3705,
  3788,
  3970,
  4058,
  4133,
  4218,
  4272,
  4325,
  4414,
  4473,
  4510,
  4545,
  4583,
  4612,
  4630,
  4675,
  4735,
  4784,
  4846,
  4901,
  4979,
  5075,
  5104,
  5126,
  5150,
  5163,
  5177,
  5188,
  5199,
  5217,
  5229,
  5241,
  5271,
  5323,
  5375,
  5419,
  5447,
  5475,
  5495,
  5551,
  5591,
  5622,
  5672,
  5712,
  5758,
  5800,
  5829,
  5848,
  5884,
  5909,
  5931,
  5948,
  5967,
  5993,
  6023,
  6043,
  6058,
  6079,
  6090,
  6098,
  6106,
  6125,
  6130,
  6138,
  6146,
  6157,
  6168,
  6176,
  6179,
  6188,
  6193,
  6197,
  6204,
  6207,
  6213,
  6216,
  6221,
  6225,
  6230,
];
