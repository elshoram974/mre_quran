import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer_hadith/domain/prayer_hadith.dart';
import 'package:mre_quran/features/prayer_hadith/data/prayer_hadith_source.dart';
import 'package:mre_quran/features/prayer/domain/prayer_countdowns.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';

import '../../helpers/notice_phone.dart';
import '../../helpers/prayer_hadith_fixtures.dart';
import '../../helpers/prayer_soon_fixtures.dart';

/// A Wednesday morning in Cairo, after Fajr's iqama and before Dhuhr.
final _now = DateTime(2026, 12, 16, 10);
final _cairo = PrayerPlace(30.0444, 31.2357);

PrayerSettings _settings({bool before = true, bool iqama = true}) =>
    PrayerSettings(
      alerts: DailyPrayer.values.toSet(),
      beforeReminder: true,
      beforeCountdown: before,
      iqamaReminder: true,
      iqamaCountdown: iqama,
      automaticLocation: false,
    );

List<PrayerCountdown> _compute(PrayerSettings settings, {DateTime? now}) =>
    PrayerCountdown.compute(
      place: _cairo,
      settings: settings,
      now: now ?? _now,
      days: 3,
    );

/// A hadith list that is read only when [done] completes.
class _SlowHadith extends PrayerHadithSource {
  final Completer<PrayerHadithBook> done = Completer();

  @override
  Future<PrayerHadithBook> load() => done.future;
}

void main() {
  group('the count downs', () {
    test('the one before the adhan and the one to the iqama are one', () {
      final dhuhr = _compute(_settings()).first;
      expect(dhuhr.prayer, DailyPrayer.dhuhr);
      expect(dhuhr.start, dhuhr.adhan.subtract(const Duration(minutes: 15)));
      expect(dhuhr.turn, dhuhr.adhan);
      expect(dhuhr.end.isAfter(dhuhr.adhan), isTrue);
      expect(dhuhr.key, 'dhuhr:2026-12-16');
    });

    test('with one of the two, it runs over that one alone', () {
      final before = _compute(_settings(iqama: false)).first;
      expect(before.turn, before.adhan);
      expect(before.end, before.adhan);
      expect(before.start.isBefore(before.adhan), isTrue);
      final after = _compute(_settings(before: false)).first;
      expect(after.start, after.adhan);
      expect(after.turn, after.end);
      expect(after.end.isAfter(after.adhan), isTrue);
    });

    test('with neither there is none', () {
      expect(_compute(_settings(before: false, iqama: false)), isEmpty);
    });

    test('one running now stays, one over goes', () {
      final dhuhr = _compute(_settings()).first;
      final waiting = _compute(
        _settings(),
        now: dhuhr.adhan.add(const Duration(minutes: 1)),
      ).first;
      expect(waiting.key, dhuhr.key);
      final later = _compute(_settings(), now: dhuhr.end).first;
      expect(later.prayer, DailyPrayer.asr);
    });

    test('the Friday prayer has no count to an iqama', () {
      final friday = _compute(
        _settings(),
        now: DateTime(2026, 12, 18, 10),
      ).first;
      expect(friday.prayer, DailyPrayer.dhuhr);
      expect(friday.iqama, isNull);
    });
  });

  group('the iPhone is handed them', () {
    NoticePhone? open;
    tearDown(() {
      open?.close();
      open = null;
    });

    NoticePhone phone(TargetPlatform platform, PrayerSettings settings) {
      final made = NoticePhone(platform: platform, now: _now);
      made.prayers.settings = settings;
      return open = made;
    }

    test('with their words, beside the notices', () async {
      final p = phone(TargetPlatform.iOS, _settings());
      await p.start();
      final first = p.activities.plans.last.first;
      expect(first.key, 'dhuhr:2026-12-16');
      expect(first.title, contains('الظهر'));
      expect(first.line, contains('الأذان'));
      expect(first.afterTitle, contains('إقامة'));
      expect(first.afterLine, contains('الإقامة'));
      // The notices stay as they were: the count downs are beside them.
      expect(p.plugin.once, isNotEmpty);
    });

    test('only before the adhan: then it says the time has come', () async {
      final p = phone(TargetPlatform.iOS, _settings(iqama: false));
      await p.start();
      final first = p.activities.plans.last.first;
      expect(first.turn, first.end);
      expect(first.afterTitle, contains('حان'));
      expect(first.afterLine, isEmpty);
    });

    test('none once they are switched off, or with no reminders', () async {
      final p = phone(TargetPlatform.iOS, _settings());
      await p.start();
      await p.notifier.setBeforeCountdown(false);
      await p.notifier.setIqamaCountdown(false);
      await p.settle();
      expect(p.activities.plans.last, isEmpty);
      await p.notifier.setBeforeCountdown(true);
      await p.settle();
      expect(p.activities.plans.last, isNotEmpty);
    });

    test('before anything slower, so a short visit is enough', () async {
      final p = phone(TargetPlatform.iOS, _settings());
      final hadith = _SlowHadith();
      await p.start(hadith: hadith);
      // The notices still wait for the hadith; the count downs do not.
      expect(p.activities.plans, hasLength(1));
      expect(p.activities.plans.single, isNotEmpty);
      expect(p.plugin.once.keys.where(PrayerAlertPlan.owns), isEmpty);
      hadith.done.complete(DiskPrayerHadithSource.book());
      await p.settle();
      expect(p.plugin.once.keys.where(PrayerAlertPlan.owns), isNotEmpty);
      expect(p.activities.plans, hasLength(1));
    });

    test('their failure leaves the notices planned', () async {
      final p = phone(TargetPlatform.iOS, _settings());
      p.activities.fails = true;
      await p.start();
      expect(p.activities.plans, isEmpty);
      expect(p.plugin.once.keys.where(PrayerAlertPlan.owns), isNotEmpty);
    });

    test('Android is not asked', () async {
      final p = phone(TargetPlatform.android, _settings());
      await p.start();
      expect(p.activities.plans, isEmpty);
    });
  });

  test('the platform reads each time in milliseconds', () async {
    final handed = FakePrayerActivityPlatform.sample.toMap();
    expect(handed['start'], 1000);
    expect(handed['turn'], 2000);
    expect(handed['end'], 3000);
  });
}
