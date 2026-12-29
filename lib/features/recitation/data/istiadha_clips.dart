import '../../../core/config/app_config.dart';
import '../domain/reciter.dart';

/// A recording of «أعوذ بالله من الشيطان الرجيم»: the file beside a reciter's
/// ayahs on EveryAyah, taken only when it is the one listed here.
///
/// Source: everyayah.com, `<folder>/audhubillah.mp3`, under the terms of the
/// recitations themselves (D-295).
class IstiadhaClip {
  /// Creates the clip.
  const IstiadhaClip({required this.folder, required this.sha256});

  /// The reciter's folder on EveryAyah.
  final String folder;

  /// The SHA-256 of the file.
  final String sha256;

  /// Where it is.
  Uri get uri =>
      Uri.parse('${AppConfig.recitationBase}$folder/audhubillah.mp3');
}

/// The isti'adha in a sheikh's own voice, where there is one.
///
/// EveryAyah also has a file under Ghamdi, Ayyoub and Shuraym, but it is the
/// recording of Alafasy's, byte for byte in its sound, so it is not theirs.
abstract final class IstiadhaClips {
  static const IstiadhaClip _alafasy = IstiadhaClip(
    folder: 'Alafasy_128kbps',
    sha256: 'f19b3d5bf62e6e245c63bc917bb518e90e45da9de35dc7630124ab7df9b9e22c',
  );
  static const IstiadhaClip _husary = IstiadhaClip(
    folder: 'Husary_128kbps',
    sha256: '7687775b2e0f5018ea1cb68c3edd8fb7263a36d504686c2c7f06f50de125a5c7',
  );
  static const IstiadhaClip _hudhaify = IstiadhaClip(
    folder: 'Hudhaify_128kbps',
    sha256: 'ef15c2cc2c1f57def42fe27516932b7e6413f9676ae19e4895065d5b283e0a18',
  );
  static const IstiadhaClip _aliJaber = IstiadhaClip(
    folder: 'Ali_Jaber_64kbps',
    sha256: 'a30d1505819d32f28066f8a45b62029ad769fc96e21624c5bb5b19bdace7eee5',
  );
  static const IstiadhaClip _shatri = IstiadhaClip(
    folder: 'Abu_Bakr_Ash-Shaatree_128kbps',
    sha256: 'b6cc947b66e189aaff0423ff9208c9737c6875e4e40d430d0997a725f9ec10bd',
  );

  static const Map<String, IstiadhaClip> _bySheikh = <String, IstiadhaClip>{
    'alafasy': _alafasy,
    'husary': _husary,
    'qalon-husary': _husary,
    'warsh-husary': _husary,
    'douri-husary': _husary,
    'hudhaify': _hudhaify,
    'qalon-hudhaify': _hudhaify,
    'shubah-hudhaify': _hudhaify,
    'ali-jaber': _aliJaber,
    'shatri': _shatri,
  };

  /// The clip said before a passage of [reciter]: their own, else
  /// Al-Husary's.
  static IstiadhaClip of(Reciter reciter) =>
      _bySheikh[reciter.sheikhId] ?? _husary;
}
