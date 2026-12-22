import 'platform_count_sounds.dart';

/// The three sounds of counting.
enum CountSound {
  /// One repeat counted.
  tick,

  /// A dhikr, or a lap of the tasbih, is done.
  step,

  /// The whole list, or the day's goal, is done.
  done,
}

/// What plays the counting sounds. Tests replace it to record calls.
abstract interface class CountSoundsBackend {
  /// Plays [sound] once, over whatever else is playing.
  Future<void> play(CountSound sound);
}

/// The one place the app asks for a counting sound.
///
/// Sounds are for counting adhkar, tasbih and duas only, where the app
/// vibrates too (`Haptics`); navigation, pickers and the reader stay silent.
/// The Settings switch sets [enabled], off until the person turns it on,
/// since people count in mosques. The tasbih has an option of its own that
/// turns them on there alone (`here`); one tap plays one sound whichever is
/// on.
abstract final class CountSounds {
  /// Whether the person wants the sounds wherever they count.
  static bool enabled = false;

  /// How a sound is played. Replaced in tests.
  static CountSoundsBackend backend = const PlatformCountSounds();

  /// A soft tap for one count.
  static Future<void> tick({bool here = false}) => _play(CountSound.tick, here);

  /// A chime when a step is done.
  static Future<void> step({bool here = false}) => _play(CountSound.step, here);

  /// A double chime when everything counted for is done.
  static Future<void> done({bool here = false}) => _play(CountSound.done, here);

  static Future<void> _play(CountSound sound, bool here) =>
      enabled || here ? backend.play(sound) : _nothing;

  static final Future<void> _nothing = Future<void>.value();
}
