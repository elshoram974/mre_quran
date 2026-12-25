import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/features/app_feature.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler.dart';
import 'package:mre_quran/features/prayer/domain/prayer_tuning.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/adhan/domain/adhan_settings.dart';
import 'package:mre_quran/features/prayer/data/prayer_soon_platform.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';

import '../../helpers/notice_phone.dart';

import 'package:mre_quran/features/prayer_hadith/domain/prayer_hadith.dart';

import '../../helpers/prayer_hadith_fixtures.dart';

/// Every setting that changes a prayer notice, turned on, off and moved, on an
/// Android phone and an iPhone: what the phone holds afterwards must be what
/// the settings say (nothing against them, nothing twice), and what a phone
/// that had these settings from the start holds (nothing of the old plan is
/// left behind).
/// Choices that Android keeps in its own settings, not in a notice: the
/// countdown's sound and the adhan's voice.
const Set<String> _whatTheNoticesDoNotShow = {
  'before without sound',
  'adhan voice',
};

/// The kinds of notice a change may touch; any other kind is left as it was,
/// with the same id and the same words and time.
const Set<Kind> _alwaysMoving = {Kind.renew};

final Map<String, Set<Kind>> _mayChange = {
  'fajr alert off': {Kind.atTime, Kind.before, Kind.sunrise, ..._alwaysMoving},
  'dhuhr alert off': {Kind.atTime, Kind.before, ..._alwaysMoving},
  'asr alert off': {Kind.atTime, Kind.before, ..._alwaysMoving},
  'maghrib alert off': {Kind.atTime, Kind.before, ..._alwaysMoving},
  'isha alert off': {Kind.atTime, Kind.before, ..._alwaysMoving},
  'before reminder off': {Kind.before, ..._alwaysMoving},
  'before 5 minutes': {Kind.before, ..._alwaysMoving},
  'before 45 minutes': {Kind.before, ..._alwaysMoving},
  'before without the countdown': {Kind.before, ..._alwaysMoving},
  'before without sound': {Kind.before, ..._alwaysMoving},
  'iqama off': {Kind.iqama, ..._alwaysMoving},
  'iqama off for asr': {Kind.iqama, ..._alwaysMoving},
  'iqama off for dhuhr': {Kind.iqama, ..._alwaysMoving},
  // The adhkar after the prayer follow the iqama the person set (the default
  // of the person who chose no time of their own).
  'iqama of fajr in 30 minutes': {Kind.iqama, Kind.after, ..._alwaysMoving},
  'iqama without sound': {Kind.iqama, ..._alwaysMoving},
  'adhkar after off': {Kind.after, ..._alwaysMoving},
  'adhkar after in 20 minutes': {Kind.after, ..._alwaysMoving},
  // The hadith is in the words of the notices at, before and after a prayer.
  'hadith off': {Kind.atTime, Kind.before, Kind.after, ..._alwaysMoving},
  'birdsong off': {Kind.sunrise, ..._alwaysMoving},
  'adhan off': {Kind.atTime, ..._alwaysMoving},
  'adhan voice': _alwaysMoving,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final hadithBook = plannedHadithBook();

  final everything = PrayerSettings(
    alerts: DailyPrayer.values.toSet(),
    adhkarReminder: true,
    iqamaReminder: true,
    automaticLocation: false,
  );
  NoticePhone? open;
  tearDown(() {
    open?.close();
    open = null;
  });

  /// A phone of [platform] whose saved choices are [settings] and [adhan].
  NoticePhone phone(
    TargetPlatform platform, {
    PrayerSettings? settings,
    AdhanSettings? adhan,
  }) {
    final made = NoticePhone(platform: platform);
    made.prayers.settings = settings ?? everything;
    if (adhan != null) made.adhanChoices.settings = adhan;
    open = made;
    return made;
  }

  /// What the phone holds must be what [s] and [a] say, nothing twice.
  void expectHolds(
    NoticePhone p, {
    Features features = Features.all,
    String why = '',
  }) {
    final s = p.prayers.settings;
    final a = p.adhanChoices.settings;
    final android = p.platform == TargetPlatform.android;
    final held = p.held();
    expect(p.duplicates(), isEmpty, reason: '$why: notices held twice');
    if (!features.has(AppFeature.prayerTimes) || !s.needsSchedule) {
      expect(held, isEmpty, reason: '$why: nothing is asked for');
      return;
    }
    final atTime = {
      for (final h in held)
        if (h.kind == Kind.atTime) h.slot: h,
    };
    for (final h in held) {
      final reason = '$why: ${h.kind.name} ${h.prayer.name} #${h.id}';
      switch (h.kind) {
        case Kind.atTime:
          expect(s.alerts, contains(h.prayer), reason: reason);
          expect(h.countdown, isFalse, reason: reason);
          // It carries the day's hadith about its prayer, and opens it; with
          // the hadith off it says nothing of one.
          final said = hadithBook.shownAt(
            HadithOccasion.adhan,
            h.prayer,
            h.at,
          )!;
          final carries =
              s.hadithReminder && features.has(AppFeature.prayerHadith);
          expect(
            h.body,
            carries ? contains(said.text) : isNot(contains(said.text)),
            reason: reason,
          );
        case Kind.before:
          expect(s.alerts, contains(h.prayer), reason: reason);
          expect(s.beforeReminder, isTrue, reason: reason);
          expect(h.countdown, s.beforeCountdown && android, reason: reason);
          if (!h.countdown) {
            expect(h.silent, !s.beforeSound, reason: reason);
          }
          final adhan = atTime[h.slot];
          if (adhan != null) {
            expect(
              h.at,
              adhan.at.subtract(Duration(minutes: s.beforeMinutes)),
              reason: reason,
            );
          }
        case Kind.iqama:
          expect(s.iqamaFor(h.prayer), isTrue, reason: reason);
          expect(h.prayer.isJumuahOn(h.at), isFalse, reason: reason);
          expect(h.silent, !s.iqamaSound, reason: reason);
          final adhan = atTime[h.slot];
          if (adhan != null) {
            expect(
              h.at,
              adhan.at.add(Duration(minutes: s.iqamaAfter(h.prayer))),
              reason: reason,
            );
          }
        case Kind.after:
          expect(s.adhkarReminder, isTrue, reason: reason);
        case Kind.renew:
          expect(android, isFalse, reason: reason);
        case Kind.sunrise:
          expect(s.alerts, contains(DailyPrayer.fajr), reason: reason);
          expect(a.sunriseBirds, isTrue, reason: reason);
      }
    }
    // Where each is held.
    for (final h in held) {
      if (android) {
        expect(h.holder, isNot('plugin'), reason: '$why: #${h.id} in plugin');
        if (h.holder == 'adhan') expect(h.kind, Kind.atTime);
      } else {
        expect(h.holder, 'plugin', reason: '$why: #${h.id} off the plugin');
      }
    }
    // The adhan's chain and the notices never both hold an alert's time.
    if (p.adhan.alarms.isNotEmpty) {
      expect(
        p.soon.alarms.where(
          (n) =>
              n.id >= PrayerAlertPlan.firstAtTimeId &&
              n.id < PrayerAlertPlan.firstAtTimeId + 160,
        ),
        isEmpty,
        reason: '$why: alert at prayer time held by the adhan and by a notice',
      );
    }
    // What was asked for is there.
    int count(Kind kind, DailyPrayer prayer) =>
        held.where((h) => h.kind == kind && h.prayer == prayer).length;
    final days = android ? 28 : 5;
    for (final prayer in DailyPrayer.values) {
      final on = s.alerts.contains(prayer);
      if (on) {
        expect(
          count(Kind.atTime, prayer),
          greaterThanOrEqualTo(days),
          reason: '$why: alert at ${prayer.name}',
        );
      }
      if (android && on && s.beforeReminder) {
        expect(count(Kind.before, prayer), greaterThanOrEqualTo(days));
      }
      if (android && s.iqamaFor(prayer)) {
        // The Friday prayer has none.
        expect(
          count(Kind.iqama, prayer),
          greaterThanOrEqualTo(prayer == DailyPrayer.dhuhr ? 23 : days),
          reason: '$why: iqama of ${prayer.name}',
        );
      }
      if (android && s.adhkarReminder) {
        expect(count(Kind.after, prayer), greaterThanOrEqualTo(days));
      }
    }
    if (android && s.alerts.contains(DailyPrayer.fajr) && a.sunriseBirds) {
      expect(held.where((h) => h.kind == Kind.sunrise), isNotEmpty);
    }
    if (!android) {
      // The iPhone holds 64 notifications, with its notice to open the app.
      expect(held.length, lessThanOrEqualTo(64), reason: '$why: over 64');
    }
  }

  /// Applies each change to a phone that runs, then checks it, and checks
  /// that a phone started with the result holds the same.
  final changes = <String, Future<void> Function(NoticePhone p)>{
    'fajr alert off': (p) => p.notifier.setAlert(DailyPrayer.fajr, false),
    'dhuhr alert off': (p) => p.notifier.setAlert(DailyPrayer.dhuhr, false),
    'asr alert off': (p) => p.notifier.setAlert(DailyPrayer.asr, false),
    'maghrib alert off': (p) => p.notifier.setAlert(DailyPrayer.maghrib, false),
    'isha alert off': (p) => p.notifier.setAlert(DailyPrayer.isha, false),
    'every alert off': (p) => p.notifier.setAllAlerts(false),
    'before reminder off': (p) => p.notifier.setBeforeReminder(false),
    'before 5 minutes': (p) => p.notifier.setBeforeMinutes(5),
    'before 45 minutes': (p) => p.notifier.setBeforeMinutes(45),
    'before without the countdown': (p) => p.notifier.setBeforeCountdown(false),
    'before without sound': (p) => p.notifier.setBeforeSound(false),
    'iqama off': (p) => p.notifier.setIqamaReminder(false),
    'iqama off for asr': (p) => p.notifier.setIqamaFor(DailyPrayer.asr, false),
    'iqama off for dhuhr': (p) =>
        p.notifier.setIqamaFor(DailyPrayer.dhuhr, false),
    'iqama of fajr in 30 minutes': (p) =>
        p.notifier.setIqamaMinutes(DailyPrayer.fajr, 30),
    'iqama without sound': (p) => p.notifier.setIqamaSound(false),
    'adhkar after off': (p) => p.notifier.setAdhkarReminder(false),
    'adhkar after in 20 minutes': (p) => p.notifier.setAfterMinutes(20),
    'hadith off': (p) => p.notifier.setHadithReminder(false),
    'fajr moved by 3 minutes': (p) => p.notifier.setOffset(DailyPrayer.fajr, 3),
    'summer time on': (p) => p.notifier.setDaylight(DaylightSaving.summer),
    'another method': (p) =>
        p.notifier.setMethod(PrayerMethod.muslimWorldLeague),
    'birdsong off': (p) => p.app!
        .read(adhanSettingsProvider.notifier)
        .change((s) => s.copyWith(sunriseBirds: false)),
    'adhan off': (p) => p.app!
        .read(adhanSettingsProvider.notifier)
        .change((s) => s.copyWith(playAdhan: false)),
    'adhan voice': (p) => p.app!
        .read(adhanSettingsProvider.notifier)
        .change((s) => s.copyWith(announce: false, duaAfter: false)),
    'language english': (p) => p.setLanguage('en'),
  };

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    group('on ${platform.name}', () {
      test('what the choices say is held, once, as they ask', () async {
        final p = phone(platform);
        await p.start();
        expectHolds(p, why: 'start');
      });

      for (final MapEntry(:key, :value) in changes.entries) {
        test('$key: the old plan goes and the new one is as the choices '
            'say, and as a start with them holds', () async {
          final p = phone(platform);
          await p.start();
          final before = p.snapshot();
          final kindsBefore = {for (final h in p.held()) h.id: h.kind};
          await value(p);
          await p.settle();
          expectHolds(p, why: key);
          final after = p.snapshot();
          // A change touches the kinds it is about and no other: a notice of
          // another kind stays, with its id, its time and its words.
          final may = _mayChange[key] ?? Kind.values.toSet();
          for (final id in before.keys) {
            if (may.contains(kindsBefore[id])) continue;
            expect(
              after[id],
              before[id],
              reason: '$key changed a ${kindsBefore[id]!.name} notice #$id',
            );
          }
          if (platform == TargetPlatform.android) {
            for (final h in p.held().where((h) => !before.containsKey(h.id))) {
              expect(may, contains(h.kind), reason: '$key made a ${h.kind}');
            }
          }
          // The iPhone holds the nearest of them, which a change of a later
          // day's choice leaves as it was.
          if (platform == TargetPlatform.android &&
              !_whatTheNoticesDoNotShow.contains(key)) {
            expect(
              after,
              isNot(equals(before)),
              reason: '$key changed nothing',
            );
          }

          final fresh = phone(platform, settings: p.prayers.settings)
            ..adhanChoices.settings = p.adhanChoices.settings
            ..appChoices.settings = p.appChoices.settings;
          await fresh.start();
          expect(fresh.snapshot(), after, reason: '$key left an old notice');
          fresh.close();
          open = p;
        });
      }

      test('turning a choice off and on again is the plan it was', () async {
        final p = phone(platform);
        await p.start();
        final before = p.snapshot();
        await p.notifier.setIqamaReminder(false);
        await p.notifier.setBeforeReminder(false);
        await p.notifier.setAdhkarReminder(false);
        await p.notifier.setHadithReminder(false);
        await p.settle();
        expect(p.snapshot().length, lessThan(before.length));
        await p.notifier.setIqamaReminder(true);
        await p.notifier.setBeforeReminder(true);
        await p.notifier.setAdhkarReminder(true);
        await p.notifier.setHadithReminder(true);
        await p.settle();
        expectHolds(p, why: 'back on');
        expect(p.snapshot(), before);
      });

      test('a prayer moved by minutes: each of its notices keeps its id and '
          'comes that much later, the others are as they were', () async {
        final p = phone(platform);
        await p.start();
        final before = {for (final h in p.held()) h.id: h};
        await p.notifier.setOffset(DailyPrayer.fajr, 3);
        await p.settle();
        expectHolds(p, why: 'fajr moved');
        final after = {for (final h in p.held()) h.id: h};
        var moved = 0;
        for (final MapEntry(:key, :value) in before.entries) {
          final now = after[key];
          if (value.kind == Kind.renew) continue;
          if (value.kind == Kind.sunrise) {
            expect(now?.look, value.look, reason: 'sunrise #$key');
            continue;
          }
          if (value.prayer == DailyPrayer.fajr) {
            expect(now, isNotNull, reason: '${value.kind.name} #$key left');
            expect(
              now!.at,
              value.at.add(const Duration(minutes: 3)),
              reason: '${value.kind.name} #$key',
            );
            expect(now.holder, value.holder);
            moved++;
          } else {
            expect(now?.look, value.look, reason: '${value.prayer.name} #$key');
          }
        }
        expect(moved, greaterThan(0));
      });

      test('nothing asked for holds nothing, and asking for one thing holds '
          'that and no more', () async {
        final p = phone(platform, settings: const PrayerSettings());
        await p.start();
        expect(p.emptyHanded, isTrue);
        await p.notifier.setIqamaReminder(true);
        await p.settle();
        expectHolds(p, why: 'iqama alone');
        expect(
          p.held().every((h) => h.kind == Kind.iqama || h.kind == Kind.renew),
          isTrue,
          reason: 'iqama alone brought another notice',
        );
        await p.notifier.setIqamaReminder(false);
        await p.settle();
        expect(p.emptyHanded, isTrue);
      });
    });
  }

  group('a choice made while the app is closed', () {
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      test('is planned at the next start, on ${platform.name}', () async {
        final p = phone(platform);
        await p.start();
        p.app!.dispose();
        p.app = null;
        p.prayers.settings = p.prayers.settings.copyWith(
          alerts: {DailyPrayer.fajr, DailyPrayer.isha},
          iqamaReminder: false,
        );
        await p.start();
        expectHolds(p, why: 'next start');
        expect(
          p.held().map((h) => h.prayer).toSet().difference({
            DailyPrayer.fajr,
            DailyPrayer.isha,
            DailyPrayer.dhuhr,
            DailyPrayer.asr,
            DailyPrayer.maghrib,
          }),
          isEmpty,
        );
        expect(p.held().where((h) => h.kind == Kind.iqama), isEmpty);
        expect(
          p.held().where(
            (h) =>
                h.kind == Kind.atTime &&
                h.prayer != DailyPrayer.fajr &&
                h.prayer != DailyPrayer.isha,
          ),
          isEmpty,
        );
      });

      test('a start with nothing changed hands the phone nothing, '
          'on ${platform.name}', () async {
        final p = phone(platform);
        await p.start();
        final before = p.snapshot();
        final handed = p.soon.handed;
        final calls = p.plugin.calls;
        await p.start();
        expect(p.snapshot(), before);
        expect(p.soon.handed, handed);
        expect(p.plugin.calls, calls);
      });
    }
  });

  group('the engine the audio service starts without a screen', () {
    test('plans nothing for the prayers on Android, whichever it follows, '
        'and leaves what the app planned', () async {
      final p = phone(TargetPlatform.android);
      await p.start();
      final planned = p.snapshot();
      // The phone changed its choice meanwhile (as a restore would).
      p.prayers.settings = p.prayers.settings.copyWith(
        alerts: {DailyPrayer.fajr},
      );
      final calls = p.plugin.calls;
      await p.start(soonResult: PrayerSoonResult.absent, headless: true);
      expect(p.snapshot(), planned, reason: 'a headless start changed it');
      expect(p.duplicates(), isEmpty);
      expect(
        p.plugin.once.keys.where(PrayerAlertPlan.owns),
        isEmpty,
        reason: 'a copy in the plugin',
      );
      expect(p.plugin.calls, greaterThanOrEqualTo(calls));
      // The next start that can reach Android plans it.
      await p.start();
      expectHolds(p, why: 'after the headless start');
      expect(
        p
            .held()
            .where((h) => h.kind == Kind.atTime)
            .map((h) => h.prayer)
            .toSet(),
        {DailyPrayer.fajr},
      );
    });

    test('and one whose call to Android failed gives the plugin one copy '
        'and Android none', () async {
      final p = phone(TargetPlatform.android);
      p.adhan.supported = false;
      await p.start(soonResult: PrayerSoonResult.failed);
      expect(p.duplicates(), isEmpty);
      expect(p.soon.alarms, isEmpty);
      expect(p.held(), isNotEmpty);
      expect(p.held().every((h) => h.holder == 'plugin'), isTrue);
      // The same day nothing is planned again (the plan was made); the day
      // after, Android has them and the plugin's copies go.
      await p.start();
      expect(p.duplicates(), isEmpty);
      p.clock = DateTime(2026, 12, 17, 8);
      await p.start();
      expect(p.duplicates(), isEmpty);
      expect(p.held().where((h) => h.holder == 'plugin'), isEmpty);
      expect(p.soon.alarms, isNotEmpty);
    });
  });

  group('copies an older build left in the plugin', () {
    test(
      'go at the first plan, every kind and every id of the plans',
      () async {
        final p = phone(TargetPlatform.android);
        final soonAt = DateTime(2026, 12, 17, 9);
        for (final first in [
          PrayerAlertPlan.firstAfterId,
          PrayerAlertPlan.firstAtTimeId,
          PrayerAlertPlan.firstBeforeId,
          PrayerAlertPlan.firstIqamaId,
          PrayerAlertPlan.firstSunriseId,
          PrayerAlertPlan.retiredHadithId,
        ]) {
          for (final day in [0, 3, 30, 31]) {
            final id = first + day * 5;
            if (!PrayerAlertPlan.owns(id)) continue;
            await p.plugin.scheduleOnce(
              id: id,
              at: soonAt,
              title: 'old',
              body: 'old',
              channel: ReminderChannel.prayer,
              channelName: 'old',
              payload: 'prayer-times',
            );
          }
        }
        await p.plugin.scheduleOnce(
          id: PrayerAlertPlan.renewId,
          at: soonAt,
          title: 'old',
          body: 'old',
          channel: ReminderChannel.prayer,
          channelName: 'old',
          payload: 'prayer-times',
        );
        await p.start();
        expect(
          p.plugin.once.keys.where(PrayerAlertPlan.owns),
          isEmpty,
          reason: 'an old copy is still in the plugin',
        );
        expectHolds(p, why: 'after the old copies');
      },
    );
  });
}
