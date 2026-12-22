import 'package:mre_quran/core/sounds/count_sounds.dart';

/// Notes the counting sounds asked for.
class RecordingCountSounds implements CountSoundsBackend {
  /// What was asked, in order.
  final List<CountSound> calls = [];

  @override
  Future<void> play(CountSound sound) async => calls.add(sound);
}
