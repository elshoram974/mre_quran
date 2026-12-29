import 'package:mre_quran/features/reminders/data/reminder_voices.dart';

/// Records what would be made, heard and removed.
class FakeReminderVoices implements ReminderVoices {
  FakeReminderVoices({this.supported = true, this.arabic = true});

  /// Whether this install can make sounds.
  bool supported;

  /// Whether the phone has a voice that reads Arabic.
  bool arabic;

  /// What [pick] answers; null for a person who picks nothing.
  String? file = 'تسبيح بصوتي';

  /// The words read out, and the titles they are listed under.
  final List<(String, String)> spoken = [];

  /// The sounds still on the phone.
  final Set<String> sounds = {};

  final List<String> played = [];
  int stops = 0;

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<String> speak(String text, {required String title}) async {
    if (!arabic) throw const ReminderVoiceException(noVoice: true);
    spoken.add((text, title));
    final sound = 'spoken_${spoken.length}';
    sounds.add(sound);
    return sound;
  }

  @override
  Future<({String sound, String name})?> pick({required String title}) async {
    final name = file;
    if (name == null) return null;
    sounds.add('picked');
    return (sound: 'picked', name: name);
  }

  @override
  Future<void> play(String sound) async => played.add(sound);

  @override
  Future<void> stop() async => stops++;

  @override
  Future<bool> exists(String sound) async => sounds.contains(sound);

  @override
  Future<void> keepOnly(Set<String> kept) async =>
      sounds.removeWhere((sound) => !kept.contains(sound));
}
