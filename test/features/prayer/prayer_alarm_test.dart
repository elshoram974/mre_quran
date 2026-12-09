import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/domain/eid.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alarm.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';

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
}
