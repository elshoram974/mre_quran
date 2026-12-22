import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/notifications/reminder_payload.dart';
import 'package:mre_quran/features/adhkar/domain/reminder_setting.dart';
import 'package:mre_quran/features/fasting/domain/sunnah_fasts.dart';
import 'package:mre_quran/features/prayer/application/prayer_alarms_provider.dart';
import 'package:mre_quran/features/prayer/data/prayer_soon_platform.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alarm.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/reminders/application/custom_reminders_provider.dart';
import 'package:mre_quran/features/reminders/application/reminder_clock_watcher.dart';
import 'package:mre_quran/features/reminders/domain/custom_reminder.dart';
import 'package:mre_quran/features/adhkar/application/reminders_provider.dart';
import 'package:mre_quran/features/fasting/application/fasting_reminders_provider.dart';

import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/notice_phone.dart';

/// Every plan of notices together on one phone: the prayers, the adhkar, the
/// reminders the person made, the fasts and the prayer alarms. What the owner
/// asked of them:
///
/// 1. a notice has an identity (its kind, the prayer or reminder, the day),
///    and a notice that comes again takes the place of the one before it;
/// 2. a notice of one kind never removes or replaces one of another kind, and
///    a plan made again never takes away a notice that still holds;
/// 3. one kind at one moment is one notice; two kinds at one minute are two;
/// 4. after a choice changes, exactly the notices the new choices call for.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  NoticePhone? open;
  tearDown(() {
    open?.close();
    open = null;
  });

  /// A phone of [platform] with every plan asked for: all the prayers alert
  /// with the iqama and the adhkar after them, the morning and the evening
  /// adhkar after the prayers they follow, two reminders of the person's own
  /// (one at three times of the day, one that follows Fajr), every fast, and
  /// an alarm before Fajr.
  NoticePhone everything(TargetPlatform platform, {DateTime? now}) {
    final made = NoticePhone(platform: platform, now: now);
    made.prayers.settings = PrayerSettings(
      alerts: DailyPrayer.values.toSet(),
      adhkarReminder: true,
      iqamaReminder: true,
      automaticLocation: false,
    );
    made.adhkar.saved = {
      'morning': const ReminderSetting(
        enabled: true,
        minutes: 330,
        usesDefault: true,
      ),
      'evening': const ReminderSetting(
        enabled: true,
        minutes: 1050,
        usesDefault: true,
      ),
    };
    made.custom.reminders = const [
      CustomReminder(id: 'water', title: 'Water', times: [480, 840, 1200]),
      CustomReminder(
        id: 'dua',
        title: 'Dua',
        times: [360],
        prayer: DailyPrayer.fajr,
        offset: 30,
      ),
    ];
    made.alarms.alarms = const [
      PrayerAlarm(id: 'wake', anchor: AlarmAnchor.fajr, minutes: 30),
    ];
    open = made;
    return made;
  }

  /// A phone that has the choices of [p] from the start, at [p]'s clock.
  NoticePhone fresh(NoticePhone p) {
    final made = NoticePhone(platform: p.platform, now: p.clock)
      ..prayers.settings = p.prayers.settings
      ..adhanChoices.settings = p.adhanChoices.settings
      ..appChoices.settings = p.appChoices.settings
      ..adhkar.saved = p.adhkar.saved
      ..fasting.settings = p.fasting.settings
      ..custom.reminders = p.custom.reminders
      ..alarms.alarms = p.alarms.alarms
      ..alarms.options = p.alarms.options
      ..alarms.dismissed = p.alarms.dismissed;
    return made;
  }

  /// The chain that makes [id].
  String chainOf(int id) {
    if (PrayerAlertPlan.owns(id)) return 'prayers';
    if (FastingPlan.owns(id)) return 'fasting';
    if (PrayerAlarmPlan.owns(id)) return 'alarms';
    return 'reminders';
  }

  /// What changed between two views of the phone, by id.
  ({Set<int> added, Set<int> removed, Set<int> changed}) diff(
    Map<int, String> before,
    Map<int, String> after,
  ) => (
    added: after.keys.toSet().difference(before.keys.toSet()),
    removed: before.keys.toSet().difference(after.keys.toSet()),
    changed: {
      for (final id in before.keys)
        if (after.containsKey(id) && after[id] != before[id]) id,
    },
  );

  /// The ids a reminder's plan may use: its base id and the fifteen after it.
  Set<int> window(int base) => {for (var i = 0; i <= 15; i++) base + i};

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    final android = platform == TargetPlatform.android;
    group('on ${platform.name}', () {
      test(
        'every chain plans, and no id is held twice or by two chains',
        () async {
          final p = everything(platform);
          await p.start(every: true);
          expect(p.everyDuplicate(), isEmpty);
          final chains = {for (final held in p.everyId()) chainOf(held.id)};
          expect(chains, {'prayers', 'fasting', 'alarms', 'reminders'});
          // The ids of the reminders (which are hashes) are those of the
          // reminders asked for, and in none of the other chains' ranges.
          final expected = {
            ...window(ReminderPayload.notificationId('morning')),
            ...window(ReminderPayload.notificationId('evening')),
            for (var i = 0; i < CustomReminder.maxSlots; i++) ...{
              CustomRemindersNotifier.notificationId('water', i),
              CustomRemindersNotifier.notificationId('dua', i),
            },
          };
          for (final held in p.everyId()) {
            if (chainOf(held.id) != 'reminders') continue;
            expect(
              expected,
              contains(held.id),
              reason: 'a stray id ${held.id}',
            );
          }
          // The prayers' kinds have each their own range.
          final kinds = {for (final h in p.held()) h.kind};
          expect(kinds.length, greaterThanOrEqualTo(android ? 6 : 4));
        },
      );

      test('a start with nothing changed hands the phone nothing, '
          'and a start the next minute neither', () async {
        final p = everything(platform);
        await p.start(every: true);
        final before = p.everySnapshot();
        final calls = p.plugin.calls;
        final handed = p.soon.handed;
        p.clock = p.clock.add(const Duration(minutes: 1));
        await p.start(every: true);
        expect(p.everySnapshot(), before);
        expect(p.plugin.calls, calls);
        expect(p.soon.handed, handed);
      });

      test(
        'the plan of the next day replaces the plan of the day before, '
        'and is the plan of a phone that had the choices from the start',
        () async {
          final p = everything(platform);
          await p.start(every: true);
          p.clock = DateTime(2026, 12, 17, 8);
          await p.start(every: true);
          expect(p.everyDuplicate(), isEmpty);
          final other = fresh(p)..zone = p.zone;
          open = other;
          await other.start(every: true);
          final change = diff(other.everySnapshot(), p.everySnapshot());
          expect(change.added, isEmpty, reason: 'a notice the day before left');
          expect(change.removed, isEmpty, reason: 'a notice that did not come');
          expect(change.changed, isEmpty, reason: 'an old notice not replaced');
          p.close();
        },
      );

      test('the date turning at midnight plans again, and a later start of '
          'the same day does not', () async {
        final p = everything(platform, now: DateTime(2026, 12, 16, 23, 59));
        await p.start(every: true);
        final calls = p.plugin.calls;
        p.clock = DateTime(2026, 12, 16, 23, 59, 40);
        await p.start(every: true);
        expect(p.plugin.calls, calls, reason: 'the same day, planned again');
        p.clock = DateTime(2026, 12, 17, 0, 0, 30);
        await p.start(every: true);
        expect(p.plugin.calls, greaterThan(calls));
        expect(p.everyDuplicate(), isEmpty);
        final other = fresh(p);
        await other.start(every: true);
        expect(p.everySnapshot(), other.everySnapshot());
        other.close();
      });

      test('a clock set back plans again from the clock it now has', () async {
        final p = everything(platform);
        await p.start(every: true);
        p.clock = DateTime(2026, 12, 14, 9);
        await p.start(every: true);
        expect(p.everyDuplicate(), isEmpty);
        final other = fresh(p);
        await other.start(every: true);
        expect(p.everySnapshot(), other.everySnapshot());
        other.close();
      });

      test('a new time zone plans again, once', () async {
        final p = everything(platform);
        await p.start(every: true);
        p.surroundings = 'another zone';
        p.zone = 'Asia/Riyadh';
        final calls = p.plugin.calls + p.soon.handed;
        await p.start(every: true);
        expect(p.plugin.calls + p.soon.handed, greaterThan(calls));
        expect(p.everyDuplicate(), isEmpty);
        final again = p.plugin.calls + p.soon.handed;
        await p.start(every: true);
        expect(p.plugin.calls + p.soon.handed, again);
        // The clock watcher says it has moved, and every plan is made again
        // without leaving a second copy.
        final watcher = p.app!.read(reminderClockWatcherProvider.notifier);
        p.zone = 'Africa/Cairo';
        p.surroundings = 'phone';
        await watcher.check();
        await p.settle();
        expect(p.everyDuplicate(), isEmpty);
        final other = fresh(p);
        await other.start(every: true);
        expect(p.everySnapshot(), other.everySnapshot());
        other.close();
      });

      test(
        'the end of summer time moves no notice by a day or an hour',
        () async {
          final p = everything(platform, now: DateTime(2026, 10, 27, 10));
          await p.start(every: true);
          final fajr = [
            for (final h in p.held())
              if (h.kind == Kind.atTime && h.prayer == DailyPrayer.fajr) h.at,
          ]..sort();
          expect(fajr, isNotEmpty);
          for (var i = 1; i < fajr.length; i++) {
            final a = fajr[i - 1];
            final b = fajr[i];
            expect(
              DateTime(a.year, a.month, a.day + 1),
              DateTime(b.year, b.month, b.day),
              reason: 'a day skipped or doubled between $a and $b',
            );
          }
          // Fajr is before sunrise on every day, whichever side of the change.
          for (final at in fajr) {
            expect(at.hour, inInclusiveRange(3, 6), reason: '$at');
          }
          expect(p.everyDuplicate(), isEmpty);
        },
      );

      test('what the person allowed or refused: nothing is noted as planned '
          'that the phone refused', () async {
        final p = everything(platform);
        p.plugin.refusing = true;
        await p.start(every: true);
        expect(p.plugin.once, isEmpty);
        expect(p.plugin.scheduled, isEmpty);
        // They allow it (the phone says so, and the app plans every plan
        // afresh).
        p.plugin.refusing = false;
        p.surroundings = 'allowed';
        p.app!.read(reminderClockWatcherProvider.notifier).planAgain();
        await p.settle();
        expect(p.everyDuplicate(), isEmpty);
        final other = fresh(p);
        await other.start(every: true);
        expect(p.everySnapshot(), other.everySnapshot());
        other.close();
        if (android) {
          expect(p.soon.alarms, isNotEmpty);
        } else {
          expect(p.plugin.once, isNotEmpty);
        }
      });

      test('a plan the phone refused is not noted as made: the next start '
          'makes it', () async {
        final p = everything(platform);
        p.plugin.refusing = true;
        await p.start(every: true);
        expect(p.plugin.once, isEmpty);
        p.plugin.refusing = false;
        await p.start(every: true);
        expect(p.everyDuplicate(), isEmpty);
        final other = fresh(p);
        await other.start(every: true);
        expect(p.everySnapshot(), other.everySnapshot());
        other.close();
      });

      test('the background re-plan of a new day is the plan the app makes, '
          'and the app that opens after it plans nothing again', () async {
        final p = everything(platform);
        await p.start(every: true);
        p.app!.dispose();
        p.app = null;
        p.clock = DateTime(2026, 12, 17, 3);
        await p.background();
        expect(p.everyDuplicate(), isEmpty);
        final calls = p.plugin.calls;
        final handed = p.soon.handed;
        final afterBackground = p.everySnapshot();
        await p.start(every: true);
        expect(p.everySnapshot(), afterBackground);
        expect(p.plugin.calls, calls);
        expect(p.soon.handed, handed);
        final other = fresh(p);
        await other.start(every: true);
        expect(p.everySnapshot(), other.everySnapshot());
        other.close();
      });
    });
  }

  group('the iPhone keeps 64', () {
    test('with every plan on, never more, and the nearest first', () async {
      final p = everything(TargetPlatform.iOS);
      await p.start(every: true);
      int held() => p.plugin.once.length + p.plugin.scheduled.length;
      expect(held(), lessThanOrEqualTo(64));
      expect(held(), greaterThan(40));
      // The prayer alarm's notices, the prayers' own and the adhkar come
      // before the later days'.
      expect(p.plugin.once.keys.where(PrayerAlarmPlan.owns), isNotEmpty);
      expect(p.plugin.once.keys.where(PrayerAlertPlan.owns), isNotEmpty);
      // As the day goes, what was held back is handed over, still within 64.
      for (final hour in [13, 17, 21]) {
        p.clock = DateTime(2026, 12, 16, hour);
        await p.planned.replan();
        expect(held(), lessThanOrEqualTo(64), reason: 'at $hour');
        expect(p.everyDuplicate(), isEmpty);
      }
    });

    test('turning the hadith on gives them their share and no more: what '
        'gives way is the furthest of the reminders, never a prayer time, '
        'the sunrise, the notice to open the app or another chain', () async {
      final p = everything(TargetPlatform.iOS);
      p.prayers.settings = p.prayers.settings.copyWith(hadithReminder: false);
      await p.start(every: true);
      final before = {for (final h in p.held()) h.id: h};
      expect(before.values.where((h) => h.kind == Kind.hadith), isEmpty);
      await p.notifier.setHadithReminder(true);
      await p.settle();
      final after = {for (final h in p.held()) h.id: h};
      expect(p.everyDuplicate(), isEmpty);
      expect(after.length, lessThanOrEqualTo(64));

      final added = after.values.where((h) => h.kind == Kind.hadith).toList();
      expect(added, isNotEmpty, reason: 'the hadith must reach the phone');
      expect(
        added.length,
        lessThanOrEqualTo(PrayerAlertPlan.hadithShare(47)),
        reason: 'more than their share',
      );
      final gone = [
        for (final h in before.values)
          if (!after.containsKey(h.id)) h,
      ];
      expect(gone, isNotEmpty, reason: 'the full plan had no room for them');
      expect(
        gone.length,
        lessThanOrEqualTo(added.length),
        reason: 'the hadith took more than the room they came in',
      );
      for (final h in gone) {
        expect(
          const {Kind.before, Kind.after, Kind.iqama},
          contains(h.kind),
          reason: '${h.kind.name} #${h.id} gave way',
        );
        expect(
          PrayerAlertPlan.owns(h.id),
          isTrue,
          reason: '#${h.id} is of another chain',
        );
      }
      // What gives way is the furthest: every reminder that stays is nearer
      // than every one that went.
      final kept = [
        for (final h in after.values)
          if (before.containsKey(h.id) &&
              const {Kind.before, Kind.after, Kind.iqama}.contains(h.kind))
            h,
      ];
      for (final h in gone) {
        for (final stays in kept) {
          expect(
            stays.at.isAfter(h.at),
            isFalse,
            reason:
                '${stays.kind.name} #${stays.id} stays, '
                '${h.kind.name} #${h.id} nearer went',
          );
        }
      }
      // Everything else is as it was.
      for (final h in before.values) {
        if (gone.contains(h)) continue;
        expect(after[h.id]?.look, h.look, reason: '${h.kind.name} #${h.id}');
      }
    });
  });

  group('exact alarms refused (Android)', () {
    test('the at-time notices are in the plan of the chain that holds them: '
        'the adhan when exact alarms are allowed, Android\'s own plain notices '
        'when they are not, and never both', () async {
      final p = everything(TargetPlatform.android);
      await p.start(every: true);
      int adhanHeld() => p.adhan.alarms.length;
      int plainHeld() => p
          .held()
          .where((h) => h.kind == Kind.atTime && h.holder == 'native')
          .length;
      final total = adhanHeld();
      expect(total, greaterThan(100));
      expect(plainHeld(), 0);
      // The person takes exact alarms away: the adhan's chain goes, and its
      // moments are Android's own notices, one for each.
      p.plugin.exactAllowed = false;
      p.surroundings = 'exact refused';
      await p.notifier.reschedule();
      await p.settle();
      expect(adhanHeld(), 0);
      expect(plainHeld(), total);
      expect(p.everyDuplicate(), isEmpty);
      // And gives them back: the adhan holds them again and the notices go.
      p.plugin.exactAllowed = true;
      p.surroundings = 'exact allowed';
      await p.notifier.reschedule();
      await p.settle();
      expect(adhanHeld(), total);
      expect(plainHeld(), 0, reason: 'a plain notice stayed beside the adhan');
      expect(p.everyDuplicate(), isEmpty);
      final other = fresh(p);
      await other.start(every: true);
      expect(p.everySnapshot(), other.everySnapshot());
      other.close();
    });
  });

  group('the prayer alarms', () {
    test('an engine without the alarm clock plans nothing and leaves the '
        'plan that holds', () async {
      final p = everything(TargetPlatform.android);
      await p.start(every: true);
      final before = p.everySnapshot();
      expect(p.alarmClock.rings, isNotEmpty);
      p.alarms.alarms = const [
        PrayerAlarm(id: 'other', anchor: AlarmAnchor.isha, minutes: 10),
      ];
      await p.start(
        soonResult: PrayerSoonResult.absent,
        headless: true,
        every: true,
      );
      expect(p.everyDuplicate(), isEmpty);
      expect(p.plugin.once.keys.where(PrayerAlarmPlan.owns), isEmpty);
      expect(p.everySnapshot(), before, reason: 'a headless start changed it');
      // The next start that has it plans the alarm that was saved.
      await p.start(every: true);
      expect(p.everyDuplicate(), isEmpty);
      final other = fresh(p);
      await other.start(every: true);
      expect(p.everySnapshot(), other.everySnapshot());
      other.close();
    });

    test('an alarm clock that failed leaves the notices with the plugin '
        'alone, and the rings it held do not ring beside them', () async {
      final p = everything(TargetPlatform.android);
      await p.start(every: true);
      expect(p.alarmClock.rings, isNotEmpty);
      p.alarmClock.works = false;
      await p.app!
          .read(prayerAlarmsProvider.notifier)
          .save(
            const PrayerAlarm(
              id: 'second',
              anchor: AlarmAnchor.isha,
              minutes: 20,
            ),
          );
      await p.settle();
      expect(
        p.everyDuplicate(),
        isEmpty,
        reason: 'a ring the alarm clock still holds is also a notice',
      );
    });

    test('an alarm clock that can neither take the rings nor cancel the old '
        'ones still leaves the person the notices', () async {
      final p = everything(TargetPlatform.android);
      await p.start(every: true);
      p.alarmClock
        ..works = false
        ..cancelThrows = true;
      await p.app!
          .read(prayerAlarmsProvider.notifier)
          .save(
            const PrayerAlarm(
              id: 'third',
              anchor: AlarmAnchor.isha,
              minutes: 30,
            ),
          );
      await p.settle();
      expect(p.plugin.once.keys.where(PrayerAlarmPlan.owns), isNotEmpty);
    });
  });

  group('one kind of notice does not touch another', () {
    test('a change of one chain changes the ids of that chain only', () async {
      final p = everything(TargetPlatform.android);
      await p.start(every: true);
      final morning = fixtureCatalog().collections.firstWhere(
        (c) => c.id == 'morning',
      );
      final changes = <String, Future<void> Function()>{
        'morning adhkar 45 minutes after Fajr': () => p.app!
            .read(remindersProvider.notifier)
            .setAfterPrayer(morning, DailyPrayer.fajr, 45),
        'morning adhkar off': () =>
            p.app!.read(remindersProvider.notifier).setEnabled(morning, false),
        'a reminder of the person at another time': () async {
          final current = p.app!.read(customRemindersProvider).value!.first;
          await p.app!
              .read(customRemindersProvider.notifier)
              .save(current.copyWith(times: const [480, 900, 1200]));
        },
        'a reminder of the person removed': () =>
            p.app!.read(customRemindersProvider.notifier).remove('water'),
        'a fast off': () => p.app!
            .read(fastingRemindersProvider.notifier)
            .setFast(SunnahFast.whiteDays, false),
        'the alarm off': () => p.app!
            .read(prayerAlarmsProvider.notifier)
            .setEnabled('wake', false),
        'before the prayer 20 minutes': () => p.notifier.setBeforeMinutes(20),
        'iqama off': () => p.notifier.setIqamaReminder(false),
        'dhuhr alert off': () => p.notifier.setAlert(DailyPrayer.dhuhr, false),
      };
      final owner = <String, Set<String>>{
        'morning adhkar 45 minutes after Fajr': {'reminders'},
        'morning adhkar off': {'reminders'},
        'a reminder of the person at another time': {'reminders'},
        'a reminder of the person removed': {'reminders'},
        'a fast off': {'fasting'},
        'the alarm off': {'alarms'},
        'before the prayer 20 minutes': {'prayers'},
        'iqama off': {'prayers'},
        'dhuhr alert off': {'prayers'},
      };
      for (final MapEntry(:key, :value) in changes.entries) {
        final before = p.everySnapshot();
        await value();
        await p.settle();
        final after = p.everySnapshot();
        final change = diff(before, after);
        final touched = {
          for (final id in [
            ...change.added,
            ...change.removed,
            ...change.changed,
          ])
            chainOf(id),
        };
        expect(touched, isNotEmpty, reason: '$key changed nothing');
        expect(
          touched.difference(owner[key]!),
          isEmpty,
          reason: '$key touched the notices of another chain: $touched',
        );
        expect(p.everyDuplicate(), isEmpty, reason: key);
      }
      // What is left is what a phone with these choices holds.
      final other = fresh(p);
      await other.start(every: true);
      final left = diff(other.everySnapshot(), p.everySnapshot());
      expect(left.added, isEmpty);
      expect(left.removed, isEmpty);
      expect(left.changed, isEmpty);
      other.close();
    });

    test('a reminder with several times keeps each time as a notice of its '
        'own, and one that moves takes the place of itself', () async {
      final p = everything(TargetPlatform.android);
      await p.start(every: true);
      int idOf(int index) =>
          CustomRemindersNotifier.notificationId('water', index);
      expect(
        [for (var i = 0; i < 3; i++) p.plugin.scheduled.containsKey(idOf(i))],
        [true, true, true],
      );
      final before = p.everySnapshot();
      final notifier = p.app!.read(customRemindersProvider.notifier);
      final water = p.app!.read(customRemindersProvider).value!.first;
      await notifier.save(water.copyWith(times: const [480, 900, 1200]));
      await p.settle();
      final change = diff(before, p.everySnapshot());
      expect(change.changed, {idOf(1)}, reason: 'only the moved time changes');
      expect(change.added, isEmpty);
      expect(change.removed, isEmpty);
      // Fewer times: the one that is gone goes.
      await notifier.save(water.copyWith(times: const [480, 900]));
      await p.settle();
      expect(p.plugin.scheduled.containsKey(idOf(2)), isFalse);
      expect(p.plugin.scheduled.containsKey(idOf(1)), isTrue);
      // Following Fajr instead: the repeating ones go, a notice for each day
      // comes, and none is left of the other kind.
      await notifier.save(
        water.copyWith(
          prayer: DailyPrayer.isha,
          offset: 15,
          times: const [480],
        ),
      );
      await p.settle();
      expect(p.plugin.scheduled.containsKey(idOf(0)), isFalse);
      expect([
        for (var i = 1; i <= 7; i++) p.plugin.once.containsKey(idOf(i)),
      ], everyElement(isTrue));
      // And back to a time of the day: the days' notices go.
      await notifier.save(water.copyWith(times: const [480]));
      await p.settle();
      expect([
        for (var i = 1; i <= 14; i++) p.plugin.once.containsKey(idOf(i)),
      ], everyElement(isFalse));
      expect(p.plugin.scheduled.containsKey(idOf(0)), isTrue);
      expect(p.everyDuplicate(), isEmpty);
    });

    test('a language change gives every notice its words in the new language '
        'under the same ids', () async {
      final p = everything(TargetPlatform.android);
      await p.start(every: true);
      final before = p.everySnapshot();
      await p.setLanguage('en');
      final after = p.everySnapshot();
      final change = diff(before, after);
      expect(change.added, isEmpty);
      expect(change.removed, isEmpty);
      expect(change.changed, isNotEmpty);
      expect(p.everyDuplicate(), isEmpty);
    });
  });

  group('two kinds at one minute both come, one kind at one moment once', () {
    test('the iqama, the adhkar after the prayer, the morning adhkar and a '
        "person's reminder after Fajr, and the adhan with an alarm at its "
        'time', () async {
      final p = everything(TargetPlatform.android);
      p.alarms.alarms = const [
        PrayerAlarm(
          id: 'at',
          anchor: AlarmAnchor.fajr,
          before: false,
          minutes: 0,
        ),
      ];
      await p.start(every: true);
      await p.notifier.setAfterMinutes(30);
      await p.notifier.setIqamaMinutes(DailyPrayer.fajr, 30);
      await p.settle();
      final first = DateTime(2026, 12, 17);
      bool day(DateTime at) =>
          at.year == first.year &&
          at.month == first.month &&
          at.day == first.day;
      DateTime? fajr(Kind kind) => p
          .held()
          .where(
            (h) => h.kind == kind && h.prayer == DailyPrayer.fajr && day(h.at),
          )
          .map((h) => h.at)
          .firstOrNull;
      final iqama = fajr(Kind.iqama);
      final after = fajr(Kind.after);
      final duaIds = {
        for (var i = 1; i <= 14; i++)
          CustomRemindersNotifier.notificationId('dua', i),
      };
      final custom = p.plugin.once.entries
          .where((e) => day(e.value.at) && duaIds.contains(e.key))
          .map((e) => e.value.at)
          .firstOrNull;
      final morning = p.plugin.once.entries
          .where(
            (e) =>
                day(e.value.at) &&
                window(ReminderPayload.notificationId('morning'))
                    .contains(e.key),
          )
          .map((e) => e.value.at)
          .firstOrNull;
      expect({iqama, after, custom, morning}.length, 1, reason: 'one minute');
      expect(iqama, isNotNull);
      // The adhan of that day and the alarm at its time.
      final adhan = fajr(Kind.atTime);
      expect(adhan, isNotNull);
      expect(
        p.alarmClock.rings.any((ring) => ring.at == adhan),
        isTrue,
        reason: 'the alarm at Fajr',
      );
      expect(p.everyDuplicate(), isEmpty);
    });

    test('the countdown before a prayer and the plain reminder are one '
        'notice, the countdown', () async {
      final p = everything(TargetPlatform.android);
      await p.start(every: true);
      final before = p.held().where((h) => h.kind == Kind.before).toList();
      expect(before, isNotEmpty);
      expect(before.every((h) => h.countdown), isTrue);
      // Without the countdown the same ids are the plain reminders.
      final ids = {for (final h in before) h.id};
      await p.notifier.setBeforeCountdown(false);
      await p.settle();
      final plain = p.held().where((h) => h.kind == Kind.before).toList();
      expect({for (final h in plain) h.id}, ids);
      expect(plain.any((h) => h.countdown), isFalse);
      // And the other kinds were not touched by either.
      expect(p.everyDuplicate(), isEmpty);
    });
  });

  group('ids of the reminders the app ships', () {
    test('are far from each other and from the prayers, the fasts and '
        'the alarms', () {
      final manifest = jsonDecode(
        File('assets/adhkar/manifest.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final weekly = jsonDecode(
        File('assets/reminders/weekly.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final collections = (manifest['collections']! as List<Object?>)
          .cast<Map<String, Object?>>();
      final reminders = (weekly['reminders']! as List<Object?>)
          .cast<Map<String, Object?>>();
      final bases = <String, int>{
        for (final c in collections)
          c['id']! as String: ReminderPayload.notificationId(
            c['id']! as String,
          ),
        for (final r in reminders)
          'weekly:${r['id']}': ReminderPayload.notificationId(
            'weekly:${r['id']}',
          ),
      };
      expect(bases.length, greaterThan(15));
      final claimed = <int, String>{};
      for (final MapEntry(:key, :value) in bases.entries) {
        for (final id in window(value)) {
          expect(
            claimed.containsKey(id),
            isFalse,
            reason: '$key shares an id with ${claimed[id]}',
          );
          claimed[id] = key;
          expect(
            id < PrayerAlertPlan.firstAfterId || id >= 7010000,
            isTrue,
            reason: '$key is in the notices of the prayers',
          );
        }
      }
    });
  });
}
