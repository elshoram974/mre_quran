import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/data/prayer_alarms_repository.dart';
import 'package:mre_quran/features/prayer/domain/eid.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alarm.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

final _cairo = PrayerPlace(30.0444, 31.2357);

void main() {
  // Thursday 8 October 2026, three in the morning.
  final now = DateTime(2026, 10, 8, 3);
  PrayerDay times(DateTime day) =>
      PrayerDay.compute(_cairo, PrayerMethod.egyptian, day);
  List<AlarmRing> plan(
    List<PrayerAlarm> alarms, {
    DateTime? at,
    int days = 7,
  }) => PrayerAlarmPlan.compute(
    alarms: alarms,
    place: _cairo,
    settings: const PrayerSettings(),
    now: at ?? now,
    days: days,
  );

  test('an alarm rings its hours and minutes before or after its prayer, '
      'every day', () {
    final before = plan([
      const PrayerAlarm(
        id: 'a',
        anchor: AlarmAnchor.fajr,
        hours: 1,
        minutes: 30,
      ),
    ]);
    expect(before, hasLength(7));
    expect(
      before.first.at,
      times(now).fajr.subtract(const Duration(hours: 1, minutes: 30)),
    );
    expect(before.first.prayerAt, times(now).fajr);
    final after = plan([
      const PrayerAlarm(
        id: 'b',
        anchor: AlarmAnchor.isha,
        before: false,
        minutes: 45,
      ),
    ]);
    expect(after.first.at, times(now).isha.add(const Duration(minutes: 45)));
  });

  test('chosen days only; the Friday prayer on Fridays; one that is off or '
      'past never rings', () {
    final weekly = plan([
      const PrayerAlarm(
        id: 'a',
        anchor: AlarmAnchor.dhuhr,
        weekdays: {DateTime.monday, DateTime.thursday},
      ),
    ]);
    expect(weekly.map((ring) => ring.at.weekday).toSet(), {
      DateTime.monday,
      DateTime.thursday,
    });
    final jumuah = plan([
      const PrayerAlarm(id: 'j', anchor: AlarmAnchor.jumuah, minutes: 0),
    ]);
    expect(jumuah, hasLength(1));
    expect(jumuah.single.at, times(DateTime(2026, 10, 9)).dhuhr);
    expect(
      plan([
        const PrayerAlarm(id: 'o', anchor: AlarmAnchor.fajr, enabled: false),
      ]),
      isEmpty,
    );
    // Asked for after Fajr: today's has rung, tomorrow's comes first.
    final late = plan([
      const PrayerAlarm(id: 'f', anchor: AlarmAnchor.fajr, minutes: 0),
    ], at: DateTime(2026, 10, 8, 12));
    expect(late.first.at.day, 9);
  });

  test('with no day chosen it rings every day, as the form says', () {
    final rings = plan([
      const PrayerAlarm(id: 'a', anchor: AlarmAnchor.asr, weekdays: {}),
    ], days: 14);
    expect(rings.map((ring) => ring.at.weekday).toSet(), {
      for (var day = DateTime.monday; day <= DateTime.sunday; day++) day,
    });
    expect(rings, hasLength(14));
    // Saved and read back with an empty list: still every day.
    final back = PrayerAlarm.tryFromJson(
      const PrayerAlarm(id: 'a', anchor: AlarmAnchor.asr).toJson(),
    );
    expect(back!.weekdays, isEmpty);
  });

  test('none chosen is every day, all seven is the same, a subset is kept: '
      'each prayer over a 30-day window', () {
    const everyDay = [
      AlarmAnchor.fajr,
      AlarmAnchor.sunrise,
      AlarmAnchor.dhuhr,
      AlarmAnchor.asr,
      AlarmAnchor.maghrib,
      AlarmAnchor.isha,
    ];
    for (final anchor in everyDay) {
      List<AlarmRing> ringsFor(Set<int> days) => plan([
        PrayerAlarm(id: 'a', anchor: anchor, minutes: 10, weekdays: days),
      ], days: 30);
      final none = ringsFor({});
      final all = ringsFor(PrayerAlarm.allWeekdays);
      expect(none, hasLength(30), reason: anchor.name);
      expect(
        none.map((ring) => ring.at),
        all.map((ring) => ring.at),
        reason: anchor.name,
      );
      expect(none.map((ring) => ring.key), all.map((ring) => ring.key));
      final days = {
        for (final ring in none)
          DateTime(ring.at.year, ring.at.month, ring.at.day),
      };
      expect(days, hasLength(30), reason: 'one ring a calendar day');
      final subset = ringsFor({DateTime.saturday, DateTime.sunday});
      expect(subset.map((ring) => ring.prayerAt.weekday).toSet(), {
        DateTime.saturday,
        DateTime.sunday,
      }, reason: anchor.name);
      expect(subset.length, inInclusiveRange(8, 9));
    }
    const empty = PrayerAlarm(id: 'a', anchor: AlarmAnchor.fajr);
    expect(empty.everyDay, isTrue);
    expect(empty.effectiveWeekdays, PrayerAlarm.allWeekdays);
    expect(empty.copyWith(weekdays: {1}).everyDay, isFalse);
    expect(empty.copyWith(weekdays: {1}).ringsOn(2), isFalse);
  });

  test('the day edges: an alarm hours after Isha rings past midnight on '
      'the day of its prayer, and the 30 days cross a clock change', () {
    // Eight hours after Isha is after midnight; asked for just after
    // midnight, last evening's Isha still has one to ring.
    const late = PrayerAlarm(
      id: 'l',
      anchor: AlarmAnchor.isha,
      before: false,
      hours: 8,
      minutes: 0,
    );
    final first = plan([late], at: DateTime(2026, 10, 8, 0, 5)).first;
    expect(first.prayerAt.day, 7);
    expect(first.at.day, 8);
    expect(first.at.isAfter(DateTime(2026, 10, 8, 0, 5)), isTrue);
    // Saturday's Isha with Saturday only: rings early on Sunday morning
    // even though Sunday is not chosen; Sunday's prayer day is not.
    const saturdayOnly = PrayerAlarm(
      id: 's',
      anchor: AlarmAnchor.isha,
      before: false,
      hours: 8,
      minutes: 0,
      weekdays: {DateTime.saturday},
    );
    final rings = plan([saturdayOnly], at: DateTime(2026, 10, 8), days: 7);
    expect(rings.single.prayerAt.weekday, DateTime.saturday);
    expect(rings.single.at.weekday, DateTime.sunday);
    // 30 days over the end of European summer time (25 October 2026) and
    // the American one (1 November): still one ring a calendar day.
    final across = plan(
      [const PrayerAlarm(id: 'z', anchor: AlarmAnchor.fajr)],
      at: DateTime(2026, 10, 20, 1),
      days: 30,
    );
    expect(across, hasLength(30));
    expect(across.map((ring) => ring.key).toSet(), hasLength(30));
  });

  test('after a ring (or its snooze) the next one is the next day, with '
      'no day chosen', () {
    const alarm = PrayerAlarm(id: 'a', anchor: AlarmAnchor.fajr, minutes: 30);
    final ring = plan([alarm]).first;
    // The snooze ends ten minutes after the ring; planned again then, the
    // next ring is tomorrow's, not skipped and not today's again.
    final afterSnooze = plan([
      alarm,
    ], at: ring.at.add(const Duration(minutes: 10))).first;
    expect(
      afterSnooze.at.difference(ring.at).inHours,
      inInclusiveRange(23, 25),
    );
    expect(afterSnooze.key, isNot(ring.key));
    // Planned in the minute it rings: it is not planned twice.
    expect(plan([alarm], at: ring.at).first.key, isNot(ring.key));
  });

  test('an alarm with no day chosen keeps it through storage and the '
      'repository, and rings every day afterwards', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final repository = LocalPrayerAlarmsRepository(SharedPreferencesAsync());
    const alarm = PrayerAlarm(id: 'a', anchor: AlarmAnchor.dhuhr);
    await repository.save([alarm]);
    final loaded = await repository.load();
    expect(loaded, [alarm]);
    expect(loaded.single.weekdays, isEmpty);
    expect(jsonEncode(alarm.toJson()), contains('"weekdays":[]'));
    // Saved by an older version without the field: the same.
    final old = PrayerAlarm.tryFromJson({
      'id': 'o',
      'anchor': 'asr',
      'hours': 0,
      'minutes': 30,
    });
    expect(old!.everyDay, isTrue);
    // A subset survives too, sorted.
    await repository.save([
      alarm.copyWith(weekdays: {5, 1}),
    ]);
    expect((await repository.load()).single.weekdays, {1, 5});
    expect(plan(loaded, days: 14), hasLength(14));
  });

  test('the Eid prayer alarm rings on the Eid only', () {
    final rings = plan(
      [const PrayerAlarm(id: 'e', anchor: AlarmAnchor.eid, minutes: 30)],
      at: DateTime(2027, 3, 5),
      days: 10,
    );
    expect(rings, hasLength(1));
    expect(
      rings.single.at,
      Eid.prayerTime(times(DateTime(2027, 3, 9)))
          .subtract(const Duration(minutes: 30)),
    );
  });

  test('each ring has an id of its own in the alarms\' range, and a key '
      'that stays from plan to plan', () {
    final alarms = [
      for (var i = 0; i < PrayerAlarm.maxAlarms; i++)
        PrayerAlarm(id: '$i', anchor: AlarmAnchor.values[i % 7]),
    ];
    final rings = plan(alarms, days: PrayerAlertPlan.maxDays);
    expect(rings.map((ring) => ring.id).toSet(), hasLength(rings.length));
    expect(rings.every((ring) => PrayerAlarmPlan.owns(ring.id)), isTrue);
    expect(rings.any((ring) => PrayerAlertPlan.owns(ring.id)), isFalse);
    final tomorrow = plan(alarms, at: DateTime(2026, 10, 9, 3));
    final key = plan(alarms).firstWhere((r) => r.at.day == 10).key;
    expect(tomorrow.map((ring) => ring.key), contains(key));
  });

  group('the notice before a ring', () {
    test('comes the lead before it, through midnight too', () {
      final ring = AlarmRing(
        id: PrayerAlarmPlan.firstId,
        key: 'k',
        at: DateTime(2026, 10, 9, 0, 10),
        alarm: const PrayerAlarm(id: 'n', anchor: AlarmAnchor.isha),
        prayerAt: DateTime(2026, 10, 8, 18, 30),
      );
      expect(ring.noticeAt(30), DateTime(2026, 10, 8, 23, 40));
      expect(ring.noticeAt(120), DateTime(2026, 10, 8, 22, 10));
      expect(ring.noticeAt(0), isNull, reason: 'off');
    });

    test('an alarm set to another time is another ring, so a dismissed one '
        'does not hide it', () {
      const alarm = PrayerAlarm(id: 'n', anchor: AlarmAnchor.fajr);
      final ring = plan([alarm]).first;
      expect(ring.key, startsWith(AlarmRing.keyPrefix('n')));
      expect(plan([alarm.copyWith(label: 'x')]).first.key, ring.key);
      expect(plan([alarm.copyWith(minutes: 45)]).first.key, isNot(ring.key));
      expect(
        plan([alarm.copyWith(anchor: AlarmAnchor.dhuhr)]).first.key,
        isNot(ring.key),
      );
    });

    test('has ids of its own, owned by the alarms and no one else', () {
      final alarms = [
        for (var i = 0; i < PrayerAlarm.maxAlarms; i++)
          PrayerAlarm(id: '$i', anchor: AlarmAnchor.values[i % 7]),
      ];
      final rings = plan(alarms, days: PrayerAlertPlan.maxDays);
      final ids = {
        for (final ring in rings) ring.id,
        for (final ring in rings) PrayerAlarmPlan.noticeId(ring),
      };
      expect(ids, hasLength(rings.length * 2));
      expect(ids.every(PrayerAlarmPlan.owns), isTrue);
      expect(ids.any(PrayerAlertPlan.owns), isFalse);
    });

    test('the lead is an hour unless chosen, and what was chosen is kept', () {
      const options = PrayerAlarmOptions(upcomingMinutes: 120);
      expect(
        PrayerAlarmOptions.fromJson(options.toJson()).upcomingMinutes,
        120,
      );
      const thirty = PrayerAlarmOptions(upcomingMinutes: 30);
      expect(PrayerAlarmOptions.fromJson(thirty.toJson()).upcomingMinutes, 30);
      expect(const PrayerAlarmOptions().upcomingMinutes, 60);
      int read(Map<String, Object> json) =>
          PrayerAlarmOptions.fromJson(json).upcomingMinutes;
      expect(read({}), 60);
      expect(read({'noticeMinutes': 7}), 60);
      // Saved by the earlier version: its default follows the new one.
      expect(read({'upcomingMinutes': 30}), 60);
      expect(read({'upcomingMinutes': 120}), 120);
      expect(read({'upcomingMinutes': 0}), 0);
    });
  });

  test('an alarm that is off has no ring, so no notice either', () {
    expect(
      plan([
        const PrayerAlarm(id: 'o', anchor: AlarmAnchor.fajr, enabled: false),
      ]),
      isEmpty,
    );
  });

  test('an alarm survives storage; bad entries are skipped', () {
    const alarm = PrayerAlarm(
      id: 'a',
      anchor: AlarmAnchor.maghrib,
      before: false,
      hours: 2,
      minutes: 15,
      weekdays: {DateTime.friday},
      label: 'Quran',
      enabled: false,
    );
    expect(PrayerAlarm.tryFromJson(alarm.toJson()), alarm);
    expect(
      parsePrayerAlarms([
        alarm.toJson(),
        {'id': 'x', 'anchor': 'noon', 'hours': 0, 'minutes': 0},
        {'id': 'y', 'anchor': 'fajr', 'hours': 40, 'minutes': 0},
        42,
      ]),
      [alarm],
    );
  });

  test('an alarm keeps its sound; one saved before sounds existed rings '
      'the takbir', () {
    const picked = PrayerAlarm(
      id: 'p',
      anchor: AlarmAnchor.fajr,
      tone: AlarmTone(
        source: AlarmToneSource.phone,
        uri: 'content://media/internal/audio/media/12',
        name: 'Morning',
      ),
    );
    expect(PrayerAlarm.tryFromJson(picked.toJson()), picked);
    const phone = PrayerAlarm(
      id: 'd',
      anchor: AlarmAnchor.fajr,
      tone: AlarmTone.phoneDefault,
    );
    expect(PrayerAlarm.tryFromJson(phone.toJson()), phone);
    final old = PrayerAlarm.tryFromJson({
      'id': 'o',
      'anchor': 'fajr',
      'hours': 0,
      'minutes': 30,
    });
    expect(old?.tone, AlarmTone.takbir);
    // A picked sound without its address cannot ring: the takbir instead.
    final broken = PrayerAlarm.tryFromJson({
      ...phone.toJson(),
      'tone': {'source': 'phone'},
    });
    expect(broken?.tone, AlarmTone.takbir);
  });

  test('the shared alarm settings survive storage; anything unreadable takes '
      'its default', () {
    const options = PrayerAlarmOptions(
      snoozeMinutes: 15,
      volumeKeys: AlarmVolumeKeys.stop,
      vibrate: false,
    );
    expect(PrayerAlarmOptions.fromJson(options.toJson()), options);
    expect(
      PrayerAlarmOptions.fromJson({'snoozeMinutes': 7, 'volumeKeys': 'x'}),
      const PrayerAlarmOptions(),
    );
    expect(PrayerAlarmOptions.fromJson(null), const PrayerAlarmOptions());
  });

  test('a file, the further tones and the new choices are kept, and what is '
      'out of range is not', () {
    const file = AlarmTone(
      source: AlarmToneSource.file,
      uri: 'tone_1',
      name: 'x',
    );
    expect(AlarmTone.tryFromJson(file.toJson()), file);
    expect(AlarmTone.tryFromJson({'source': 'file'}), isNull);
    expect(
      AlarmTone.tryFromJson({'source': 'soft'})?.source,
      AlarmToneSource.soft,
    );
    const options = PrayerAlarmOptions(
      volume: 75,
      riseSeconds: 60,
      ringMinutes: 30,
    );
    expect(PrayerAlarmOptions.fromJson(options.toJson()), options);
    expect(
      PrayerAlarmOptions.fromJson({'volume': 3, 'ringMinutes': 0}),
      const PrayerAlarmOptions(),
    );
  });
}
