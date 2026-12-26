import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/features/app_feature.dart';
import 'package:mre_quran/core/notifications/reminder_payload.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer_hadith/application/prayer_hadith_text.dart';
import 'package:mre_quran/features/prayer_hadith/domain/prayer_hadith.dart';

import '../../helpers/notice_phone.dart';
import '../../helpers/prayer_hadith_fixtures.dart';

/// The hadith about a prayer is in the notice at its time: no notice of its own
/// is planned for it, and a tap on that notice opens the hadith's page.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final book = plannedHadithBook();
  NoticePhone? open;
  tearDown(() {
    open?.close();
    open = null;
  });

  NoticePhone phone({
    TargetPlatform platform = TargetPlatform.android,
    bool adhan = true,
  }) {
    final made = NoticePhone(platform: platform);
    made.prayers.settings = made.prayers.settings.copyWith(
      alerts: DailyPrayer.values.toSet(),
      iqamaReminder: true,
      adhkarReminder: true,
    );
    if (!adhan) made.adhan.supported = false;
    return open = made;
  }

  Iterable<Held> atTime(NoticePhone p) =>
      p.held().where((h) => h.kind == Kind.atTime);

  PrayerHadith saidOf(Held h) =>
      book.shownAt(HadithOccasion.adhan, h.prayer, h.at)!;

  void expectCarried(NoticePhone p) {
    expect(atTime(p), isNotEmpty);
    for (final h in atTime(p)) {
      final said = saidOf(h);
      expect(h.body, contains(said.text), reason: '#${h.id}');
      expect(h.payload, PrayerHadithText.payload(said), reason: '#${h.id}');
    }
  }

  test(
    'the reminders before and after a prayer carry what goes with them',
    () async {
      final p = phone();
      await p.start();
      for (final (kind, occasion) in [
        (Kind.before, HadithOccasion.before),
        (Kind.after, HadithOccasion.after),
      ]) {
        final held = p.held().where((h) => h.kind == kind);
        expect(held, isNotEmpty);
        for (final h in held) {
          final said = book.shownAt(occasion, h.prayer, h.at)!;
          // The countdown keeps its line and opens out to the hadith.
          expect(
            h.countdown ? h.detail : h.body,
            contains(said.text),
            reason: '#${h.id}',
          );
        }
      }
    },
  );

  void expectBare(NoticePhone p) {
    expect(atTime(p), isNotEmpty);
    for (final h in atTime(p)) {
      expect(h.body, isNot(contains(saidOf(h).text)), reason: '#${h.id}');
      expect(h.payload, ReminderPayload.prayerTimes, reason: '#${h.id}');
    }
  }

  for (final (name, platform, adhan, holder) in [
    ("the adhan's own notice", TargetPlatform.android, true, 'adhan'),
    ("Android's plain notice", TargetPlatform.android, false, 'native'),
    ("the iPhone's notice", TargetPlatform.iOS, false, 'plugin'),
  ]) {
    test('$name carries the hadith and opens its page', () async {
      final p = phone(platform: platform, adhan: adhan);
      await p.start();
      expect(atTime(p).map((h) => h.holder).toSet(), {holder});
      expectCarried(p);
    });
  }

  test('no notice is the hadith\'s own: the same are held with it as without, '
      'and the switch takes its words out and puts them back', () async {
    final p = phone();
    await p.start();
    final held = p.everyId().toSet();

    await p.notifier.setHadithReminder(false);
    await p.settle();
    expect(p.everyId().toSet(), held);
    expectBare(p);

    await p.notifier.setHadithReminder(true);
    await p.settle();
    expect(p.everyId().toSet(), held);
    expectCarried(p);
  });

  test('Friday\'s adhan takes the ayah of Al-Jumu\'ah', () async {
    final p = phone();
    await p.start();
    final fridays = atTime(p).where(
      (h) => h.prayer == DailyPrayer.dhuhr && h.at.weekday == DateTime.friday,
    );
    expect(fridays, isNotEmpty);
    for (final h in fridays) {
      expect(saidOf(h).id, PrayerHadith.fridayAyahId);
      expect(h.body, contains('﴿${saidOf(h).text}﴾'));
    }
  });

  test('without the feature the notices say nothing of one', () async {
    final p = phone();
    await p.start(
      features: Features({
        for (final feature in AppFeature.values)
          if (feature != AppFeature.prayerHadith) feature,
      }),
    );
    expectBare(p);
  });

  test('a list that cannot be read leaves the notices without it, and the '
      'next start, with the list, puts it in', () async {
    final p = phone();
    await p.start(hadith: BrokenPrayerHadithSource());
    expectBare(p);

    await p.start();
    expectCarried(p);
  });
}
