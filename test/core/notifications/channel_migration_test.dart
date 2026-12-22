import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/notifications/channel_migration.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler.dart';

void main() {
  /// The old adhkar channel as the app made it, then as [importance],
  /// [playSound], [sound] and [vibrates] say the person left it.
  AndroidNotificationChannel old({
    String id = 'adhkar_reminders_v2',
    Importance importance = Importance.high,
    bool playSound = true,
    AndroidNotificationSound? sound = const UriAndroidNotificationSound(
      phoneNotificationSound,
    ),
    bool vibrates = true,
  }) => AndroidNotificationChannel(
    id,
    'Adhkar',
    importance: importance,
    playSound: playSound,
    sound: sound,
    enableVibration: vibrates,
  );

  String? raw(AndroidNotificationChannel channel) => switch (channel.sound) {
    RawResourceAndroidNotificationSound(:final sound) => sound,
    _ => null,
  };

  group('what the person had chosen is carried to the new channel', () {
    test('an untouched channel takes the new sound', () {
      final made = carriedOver(ReminderChannel.adhkar, old());
      expect(made.id, 'adhkar_reminders_v3');
      expect(made.name, 'Adhkar');
      expect(made.importance, Importance.high);
      expect(made.playSound, isTrue);
      expect(raw(made), 'notify_adhkar');
      expect(made.enableVibration, isTrue);
    });

    test('a blocked channel stays blocked', () {
      final made = carriedOver(
        ReminderChannel.adhkar,
        old(importance: Importance.none),
      );
      expect(made.importance, Importance.none);
    });

    test('a silent channel stays silent', () {
      final made = carriedOver(
        ReminderChannel.adhkar,
        old(importance: Importance.low, playSound: false, sound: null),
      );
      expect(made.importance, Importance.low);
      expect(made.playSound, isFalse);
      expect(made.sound, isNull);
    });

    test('a sound the person picked stays, and vibration off', () {
      const picked = UriAndroidNotificationSound('content://media/internal/7');
      final made = carriedOver(
        ReminderChannel.adhkar,
        old(sound: picked, vibrates: false),
      );
      expect(made.sound, picked);
      expect(made.enableVibration, isFalse);
    });

    test('the calm hadith notice loses its banner, not a choice', () {
      Importance moved(Importance from) => carriedOver(
        ReminderChannel.prayerHadith,
        old(id: 'prayer_hadith_v1', importance: from),
      ).importance;
      expect(moved(Importance.high), Importance.defaultImportance);
      expect(moved(Importance.low), Importance.low);
      expect(moved(Importance.none), Importance.none);
    });
  });

  group('retiring the old channels', () {
    final created = <AndroidNotificationChannel>[];
    final deleted = <String>[];
    setUp(() {
      created.clear();
      deleted.clear();
    });

    Future<void> retire({
      Future<List<AndroidNotificationChannel>?> Function()? list,
      bool failing = false,
    }) => retireOldChannels(
      list:
          list ??
          () async => [
            old(importance: Importance.none),
            old(id: 'prayer_time'),
          ],
      create: (channel) async {
        if (failing && channel.id == 'adhkar_reminders_v3') {
          throw StateError('no');
        }
        created.add(channel);
      },
      delete: (id) async => deleted.add(id),
    );

    test('makes the successors of those there, then removes all old', () async {
      await retire();
      expect(
        created.map((channel) => channel.id),
        unorderedEquals(['adhkar_reminders_v3', 'prayer_time_v2']),
      );
      expect(deleted, ReminderChannel.legacyIds);
    });

    test('a new install has none to carry over', () async {
      await retire(list: () async => null);
      expect(created, isEmpty);
      expect(deleted, ReminderChannel.legacyIds);
    });

    test('keeps the old one whose successor could not be made', () async {
      await retire(failing: true);
      expect(deleted, isNot(contains('adhkar_reminders_v2')));
      expect(deleted, contains('prayer_time'));
    });

    test('keeps every replaced one when they cannot be read', () async {
      await retire(list: () async => throw StateError('no'));
      expect(created, isEmpty);
      for (final channel in ReminderChannel.values) {
        expect(deleted, isNot(contains(channel.replaces)));
      }
      expect(deleted, contains(ReminderChannel.legacyPrayerSoonId));
    });
  });
}
