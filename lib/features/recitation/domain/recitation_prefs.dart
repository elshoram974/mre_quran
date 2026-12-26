import 'package:meta/meta.dart';

/// What the person chose for recitation playback, kept on the device only.
@immutable
class RecitationPrefs {
  /// Creates the choices; the defaults are what a new install gets.
  const RecitationPrefs({
    this.qiraaOverride,
    this.lastReciterByQiraa = const <String, String>{},
    this.storageCapBytes = defaultStorageCapBytes,
    this.allowCellular = false,
    this.cellularAsked = false,
    this.autoNextSurah = true,
    this.speed = defaultSpeed,
    this.repeat = defaultRepeat,
    this.continueToEnd = true,
    this.favouriteSheikhs = const <String>[],
    this.skipSeconds = defaultSkipSeconds,
    this.stepBySurah = false,
    this.keepHeard = true,
  });

  /// The jumps offered to the player's two seconds buttons.
  static const List<int> skipChoices = [5, 10, 15, 30];

  /// The jump of a new install.
  static const int defaultSkipSeconds = 10;

  /// Default download cap: 1 GiB.
  static const int defaultStorageCapBytes = 1024 * 1024 * 1024;

  /// Slowest allowed playback speed.
  static const double minSpeed = 0.5;

  /// Fastest allowed playback speed.
  static const double maxSpeed = 2.0;

  /// Normal playback speed.
  static const double defaultSpeed = 1.0;

  /// Fewest times an ayah is played.
  static const int minRepeat = 1;

  /// Most times an ayah is played.
  static const int maxRepeat = 99;

  /// Default number of times an ayah is played.
  static const int defaultRepeat = 1;

  /// The reading chosen by hand, or null to follow the Mushaf edition.
  final String? qiraaOverride;

  /// The reciter last used for each reading (qiraa id to reciter id).
  final Map<String, String> lastReciterByQiraa;

  /// Most bytes of downloaded audio to keep; 0 means no cap.
  final int storageCapBytes;

  /// Whether audio may download over mobile data.
  final bool allowCellular;

  /// Whether the person has been asked about mobile data once.
  final bool cellularAsked;

  /// Whether playback continues into the next surah when one ends.
  final bool autoNextSurah;

  /// Playback speed, from [minSpeed] to [maxSpeed].
  final double speed;

  /// Times each ayah is played, from [minRepeat] to [maxRepeat].
  final int repeat;

  /// Whether playing an ayah goes on to the end of its surah, not just that
  /// ayah.
  final bool continueToEnd;

  /// The ids of the sheikhs the person starred, listed first in the picker.
  final List<String> favouriteSheikhs;

  /// Seconds the player's back and forward buttons jump, one of
  /// [skipChoices].
  final int skipSeconds;

  /// Whether the player's previous and next go a surah at a time, not an
  /// ayah.
  final bool stepBySurah;

  /// Whether what is listened to stays on the phone on its own. Off, nothing
  /// new is kept: what is there already stays, and downloads are untouched.
  final bool keepHeard;

  /// Returns a copy with the given changes; [speed] and [repeat] are clamped.
  ///
  /// Set [clearQiraaOverride] to go back to following the Mushaf edition.
  RecitationPrefs copyWith({
    String? qiraaOverride,
    bool clearQiraaOverride = false,
    Map<String, String>? lastReciterByQiraa,
    int? storageCapBytes,
    bool? allowCellular,
    bool? cellularAsked,
    bool? autoNextSurah,
    double? speed,
    int? repeat,
    bool? continueToEnd,
    List<String>? favouriteSheikhs,
    int? skipSeconds,
    bool? stepBySurah,
    bool? keepHeard,
  }) {
    return RecitationPrefs(
      qiraaOverride: clearQiraaOverride
          ? null
          : (qiraaOverride ?? this.qiraaOverride),
      lastReciterByQiraa: lastReciterByQiraa ?? this.lastReciterByQiraa,
      storageCapBytes: storageCapBytes ?? this.storageCapBytes,
      allowCellular: allowCellular ?? this.allowCellular,
      cellularAsked: cellularAsked ?? this.cellularAsked,
      autoNextSurah: autoNextSurah ?? this.autoNextSurah,
      speed: (speed ?? this.speed).clamp(minSpeed, maxSpeed),
      repeat: (repeat ?? this.repeat).clamp(minRepeat, maxRepeat),
      continueToEnd: continueToEnd ?? this.continueToEnd,
      favouriteSheikhs: favouriteSheikhs ?? this.favouriteSheikhs,
      skipSeconds: skipSeconds ?? this.skipSeconds,
      stepBySurah: stepBySurah ?? this.stepBySurah,
      keepHeard: keepHeard ?? this.keepHeard,
    );
  }

  bool _sameFavourites(List<String> other) =>
      other.length == favouriteSheikhs.length &&
      [for (var i = 0; i < other.length; i++) other[i] == favouriteSheikhs[i]]
          .every((same) => same);

  bool _sameReciters(Map<String, String> other) =>
      other.length == lastReciterByQiraa.length &&
      other.entries.every((e) => lastReciterByQiraa[e.key] == e.value);

  @override
  bool operator ==(Object other) =>
      other is RecitationPrefs &&
      other.qiraaOverride == qiraaOverride &&
      _sameReciters(other.lastReciterByQiraa) &&
      other.storageCapBytes == storageCapBytes &&
      other.allowCellular == allowCellular &&
      other.cellularAsked == cellularAsked &&
      other.autoNextSurah == autoNextSurah &&
      other.speed == speed &&
      other.repeat == repeat &&
      other.continueToEnd == continueToEnd &&
      _sameFavourites(other.favouriteSheikhs) &&
      other.skipSeconds == skipSeconds &&
      other.stepBySurah == stepBySurah &&
      other.keepHeard == keepHeard;

  @override
  int get hashCode => Object.hash(
    qiraaOverride,
    Object.hashAllUnordered(
      lastReciterByQiraa.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    storageCapBytes,
    allowCellular,
    cellularAsked,
    autoNextSurah,
    speed,
    repeat,
    continueToEnd,
    Object.hashAll(favouriteSheikhs),
    skipSeconds,
    stepBySurah,
    keepHeard,
  );
}
