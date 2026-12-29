import 'package:meta/meta.dart';

/// What a reminder is heard as, in place of the phone's notification sound.
enum ReminderVoiceKind {
  /// Words read out by the phone's own speech engine.
  spoken,

  /// A sound file the person picked from the phone.
  file,
}

/// The sound of one reminder.
@immutable
class ReminderVoice {
  /// [text] read out; [sound] is empty until it is made.
  const ReminderVoice.spoken({required this.text, this.sound = ''})
    : kind = ReminderVoiceKind.spoken,
      name = '';

  /// The file the person picked, shown by its [name].
  const ReminderVoice.file({required this.name, required this.sound})
    : kind = ReminderVoiceKind.file,
      text = '';

  /// The most of a text read out: tashkeel makes it longer than a title.
  static const int maxText = 200;

  /// Which sound it is.
  final ReminderVoiceKind kind;

  /// What is read out; it may carry tashkeel the title does not.
  final String text;

  /// The picked file's name, as it was on the phone.
  final String name;

  /// The phone's own name for the sound made: a media address on Android, a
  /// file in `Library/Sounds` on iOS. A notification plays it by this.
  final String sound;

  /// Reads a voice saved by [toJson]; null for anything that cannot be heard.
  static ReminderVoice? tryFromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final sound = json['sound'];
    if (sound is! String || sound.isEmpty) return null;
    final text = json['text'];
    if (text is String && text.isNotEmpty) {
      return ReminderVoice.spoken(text: text, sound: sound);
    }
    final name = json['name'];
    return name is String ? ReminderVoice.file(name: name, sound: sound) : null;
  }

  /// Compact form for storage.
  Map<String, Object?> toJson() => {
    if (kind == ReminderVoiceKind.spoken) 'text': text else 'name': name,
    'sound': sound,
  };

  @override
  bool operator ==(Object other) =>
      other is ReminderVoice &&
      other.kind == kind &&
      other.text == text &&
      other.name == name &&
      other.sound == sound;

  @override
  int get hashCode => Object.hash(kind, text, name, sound);
}
