import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../diagnostics/app_logger.dart';
import 'reminder_scheduler.dart';

/// The phone's notification sound, as Android keeps it on a channel made
/// without one of its own.
const String phoneNotificationSound =
    'content://settings/system/notification_sound';

/// [channel] made with what the person had chosen for [old], the channel it
/// replaces: whether it is blocked or silent, how it shows, its vibration, and
/// a sound they picked themselves. What they never touched is the new
/// channel's own: its sound, and for a calm one no banner.
///
/// Android lets no app change a channel's sound, so a new sound needs a new
/// channel, which would otherwise start as if nothing had been chosen.
AndroidNotificationChannel carriedOver(
  ReminderChannel channel,
  AndroidNotificationChannel old,
) {
  final sound = old.sound;
  // By its start: the address can carry the sound's title after it.
  final untouched =
      sound == null ||
      sound is UriAndroidNotificationSound &&
          sound.sound.startsWith(phoneNotificationSound);
  final own = channel.sound;
  return AndroidNotificationChannel(
    channel.id,
    old.name,
    description: old.description,
    groupId: old.groupId,
    // The app made the old one at high: anything else is the person's choice,
    // blocked (none) and silent (low) among it.
    importance: channel.calm && old.importance == Importance.high
        ? Importance.defaultImportance
        : old.importance,
    bypassDnd: old.bypassDnd,
    playSound: old.playSound,
    sound: !old.playSound
        ? null
        : untouched && own != null
        ? RawResourceAndroidNotificationSound(own)
        : sound,
    enableVibration: old.enableVibration,
    vibrationPattern: old.vibrationPattern,
    showBadge: old.showBadge,
    enableLights: old.enableLights,
    ledColor: old.enableLights ? old.ledColor : null,
    audioAttributesUsage: old.audioAttributesUsage,
  );
}

/// Moves the person's choices to the channels that replaced others, then
/// removes the channels no longer used ([ReminderChannel.legacyIds]), so the
/// phone's settings show the ones in use only. A channel whose choices could
/// not be moved stays for the next start, so a blocked one is never forgotten.
Future<void> retireOldChannels({
  required Future<List<AndroidNotificationChannel>?> Function() list,
  required Future<void> Function(AndroidNotificationChannel channel) create,
  required Future<void> Function(String id) delete,
}) async {
  final kept = <String>{};
  try {
    final existing = {
      for (final channel
          in await list() ?? const <AndroidNotificationChannel>[])
        channel.id: channel,
    };
    for (final channel in ReminderChannel.values) {
      final old = existing[channel.replaces];
      if (old == null) continue;
      try {
        await create(carriedOver(channel, old));
      } on Object catch (error) {
        kept.add(old.id);
        AppLogger.debug('Channel not carried over: ${error.runtimeType}');
      }
    }
  } on Object catch (error) {
    kept.addAll([
      for (final channel in ReminderChannel.values) ?channel.replaces,
    ]);
    AppLogger.debug('Channels not read: ${error.runtimeType}');
  }
  for (final id in ReminderChannel.legacyIds) {
    if (kept.contains(id)) continue;
    try {
      await delete(id);
    } on Object catch (error) {
      AppLogger.debug('Old channel not removed: ${error.runtimeType}');
    }
  }
}
