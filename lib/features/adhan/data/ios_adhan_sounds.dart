import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/notifications/reminder_scheduler.dart'
    show ReminderChannel;

/// The opening of the adhan as an iOS notification sound, and the short
/// sounds of the iqama and of the reminder before a prayer. iOS lets no app
/// start a long sound by itself; a notification may play up to 30 seconds
/// of a sound in the app's `Library/Sounds`. So the first 29.5 seconds of
/// the bundled adhan, and of the Fajr adhan, ring with the prayer's alert
/// (built by `tool/audio/build_adhan_audio.py`, bundled for iOS only).
abstract interface class IosAdhanSounds {
  /// Puts the sounds where iOS finds them. Returns false when it could not.
  Future<bool> install();
}

/// Copies the bundled sounds into `Library/Sounds` whenever they differ from
/// the bundled ones.
class LibraryIosAdhanSounds implements IosAdhanSounds {
  /// Creates the installer. Tests pass where `Library` is and how an asset
  /// is read.
  const LibraryIosAdhanSounds({
    this._library = getLibraryDirectory,
    this._load,
  });

  final Future<Directory> Function() _library;
  final Future<ByteData> Function(String key)? _load;

  /// The sound of the alert at [fajr] or another prayer's time.
  static String of({required bool fajr}) =>
      fajr ? 'adhan_fajr.caf' : 'adhan_regular.caf';

  /// The sound of the notices of [channel] (the iqama's, or a reminder before
  /// a prayer's); null for a channel with none.
  static String? forChannel(ReminderChannel channel) =>
      channel.sound == null ? null : '${channel.sound}.caf';

  /// The takbir the prayer alarms ring with (`PrayerAlarmClock` in the iOS
  /// app, through AlarmKit).
  static const String alarmTakbir = 'prayer_alarm_takbir.caf';

  /// The adhan's two, each channel's own, and the alarms' takbir.
  static final List<String> _names = [
    'adhan_regular.caf',
    'adhan_fajr.caf',
    alarmTakbir,
    for (final channel in ReminderChannel.values)
      if (channel.sound != null) '${channel.sound}.caf',
  ];

  @override
  Future<bool> install() async {
    try {
      final library = await _library();
      final folder = Directory('${library.path}/Sounds');
      await folder.create(recursive: true);
      for (final name in _names) {
        final data = await (_load ?? rootBundle.load)('assets/adhan/ios/$name');
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        final file = File('${folder.path}/$name');
        // The bytes, not the size: an edited sound can keep its length (the
        // two adhans are the same size), and the old one would ring on.
        if (await file.exists() &&
            await file.length() == bytes.length &&
            _same(await file.readAsBytes(), bytes)) {
          continue;
        }
        await file.writeAsBytes(bytes, flush: true);
      }
      return true;
    } on Object {
      return false;
    }
  }

  static bool _same(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
