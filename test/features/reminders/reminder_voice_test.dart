import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/notifications/notice_plan.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/reminders/application/custom_reminders_provider.dart';
import 'package:mre_quran/features/reminders/domain/custom_reminder.dart';
import 'package:mre_quran/features/reminders/domain/reminder_voice.dart';

import '../../helpers/adhkar_app.dart';
import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/fake_reminder_voices.dart';
import '../../helpers/memory_custom_reminders_repository.dart';

CustomReminder _reminder({
  String title = 'سبحان الله',
  List<int> times = const [480],
  ReminderVoice? voice,
  int every = 0,
  int until = 0,
  ReminderRepeat repeat = ReminderRepeat.daily,
}) => CustomReminder(
  id: 'a',
  title: title,
  times: times,
  voice: voice,
  every: every,
  until: until,
  repeat: repeat,
);

Future<FakeReminderScheduler> _open(
  WidgetTester tester,
  FakeReminderVoices voices,
  MemoryCustomRemindersRepository repository, {
  String? id,
  String locale = 'ar',
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeData? theme,
}) async {
  final scheduler = await pumpAdhkarApp(
    tester,
    at: AppRoute.reminders.path,
    locale: locale,
    size: size,
    textScale: textScale,
    theme: theme,
    customReminders: repository,
    overrides: [reminderVoicesProvider.overrideWithValue(voices)],
  );
  await tester.pumpAndSettle();
  // Opened over the list, which saving goes back to.
  unawaited(
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .push(AppRoute.reminderEditPath(id)),
  );
  await tester.pumpAndSettle();
  return scheduler;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// What the field of the words read out holds.
String _read(WidgetTester tester) => tester
    .widget<EditableText>(
      find.descendant(
        of: find.ancestor(
          of: find.text('النص المنطوق'),
          matching: find.byType(TextField),
        ),
        matching: find.byType(EditableText),
      ),
    )
    .controller
    .text;

void main() {
  group('the model', () {
    test('keeps the sound and the interval through storage', () {
      final saved = _reminder(
        voice: const ReminderVoice.spoken(
          text: 'سُبْحَانَ اللَّهِ',
          sound: 's',
        ),
        every: 30,
        until: 600,
      );
      final read = CustomReminder.tryFromJson(saved.toJson())!;
      expect(read.voice, saved.voice);
      expect((read.every, read.until), (30, 600));
      expect(read.copyWith(enabled: false).voice, saved.voice);
      final file = _reminder(
        voice: const ReminderVoice.file(name: 'ذكر', sound: 'f'),
      );
      expect(CustomReminder.tryFromJson(file.toJson())!.voice, file.voice);
    });

    test('one without a sound is stored as it was before', () {
      expect(
        _reminder().toJson().keys,
        isNot(anyOf(contains('voice'), contains('every'), contains('until'))),
      );
    });

    test('a sound that was never made is not kept', () {
      final saved = _reminder(voice: const ReminderVoice.spoken(text: 'ذكر'));
      expect(CustomReminder.tryFromJson(saved.toJson())!.voice, isNull);
    });

    test('comes every so often between two times, over midnight too', () {
      final day = _reminder(every: 120, until: 14 * 60).normalized();
      expect(day.slots.map((slot) => slot.minutes), [480, 600, 720, 840]);
      final night = _reminder(
        times: const [23 * 60],
        every: 60,
        until: 60,
      ).normalized();
      expect(night.times, [23 * 60]);
      expect(night.slots.map((slot) => slot.minutes), [1380, 0, 60]);
    });

    test('only a daily one comes every so often', () {
      final weekly = _reminder(
        every: 60,
        until: 600,
        repeat: ReminderRepeat.weekly,
      ).normalized();
      expect((weekly.every, weekly.until), (0, 0));
    });

    test('more comings than a phone holds are refused', () {
      expect(_reminder(every: 30, until: 22 * 60).normalized().problem, isNull);
      expect(
        _reminder(
          times: const [0],
          every: 30,
          until: 1439,
        ).normalized().problem,
        ReminderProblem.tooManyRepeats,
      );
    });
  });

  test('each sound has a notification channel of its own', () {
    String of(String? voice) =>
        LocalReminderScheduler.channelId(ReminderChannel.custom, voice);
    expect(of(null), ReminderChannel.custom.id);
    expect(of('a'), isNot(of('b')));
    expect(of('a'), contains('_voice_'));
  });

  test('a planned notice keeps its sound', () {
    const entry = NoticeEntry.repeating(
      id: 1,
      minutes: 60,
      title: 't',
      body: 'b',
      channel: ReminderChannel.custom,
      channelName: 'n',
      payload: 'p',
      voice: 'content://sound/1',
    );
    expect(NoticeEntry.fromJson(entry.toJson()).voice, 'content://sound/1');
    expect(NoticeEntry.fromJson(entry.toJson()).stamp, entry.stamp);
  });

  test('frequent reminders leave the prayers their days on an iPhone', () {
    final now = DateTime(2026, 6, 1, 0, 5);
    final wanted = [
      // Five prayers a day for ten days.
      for (var day = 0; day < 10; day++)
        for (var prayer = 0; prayer < 5; prayer++)
          NoticeEntry.once(
            id: day * 10 + prayer,
            at: DateTime(2026, 6, 1 + day, 4 + prayer * 4),
            title: 't',
            body: 'b',
            channel: ReminderChannel.prayer,
            channelName: 'n',
            payload: 'p',
          ),
      for (var i = 0; i < 58; i++)
        NoticeEntry.repeating(
          id: 1000 + i,
          minutes: 60 + i * 20,
          title: 't',
          body: 'b',
          channel: ReminderChannel.custom,
          channelName: 'n',
          payload: 'p',
        ),
    ];
    final kept = NoticePlan.select(wanted, now: now, budget: 64);
    expect(
      kept.where((e) => e.channel == ReminderChannel.custom),
      hasLength(32),
    );
    expect(kept.where((e) => e.at != null), hasLength(32));
  });

  group('the form', () {
    testWidgets('offers no sound where the phone cannot make one', (
      tester,
    ) async {
      await _open(
        tester,
        FakeReminderVoices(supported: false),
        MemoryCustomRemindersRepository(),
      );
      expect(find.text('صوت التذكير'), findsNothing);
    });

    testWidgets('reads the title until the person writes it otherwise, and '
        'saves the sound', (tester) async {
      final voices = FakeReminderVoices();
      final repository = MemoryCustomRemindersRepository();
      final scheduler = await _open(tester, voices, repository);
      await tester.enterText(find.byType(EditableText).first, 'سبحان الله');
      await tester.pumpAndSettle();
      await _tap(tester, find.text('قراءة النص'));
      expect(_read(tester), 'سبحان الله');

      await tester.enterText(
        find.byType(EditableText).last,
        'سُبْحَانَ اللَّهِ',
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const ValueKey('reminderListen')));
      expect(voices.spoken, [('سُبْحَانَ اللَّهِ', 'سبحان الله')]);
      expect(voices.played, ['spoken_1']);

      await _tap(tester, find.text('حفظ التذكير'));
      final saved = repository.reminders.single;
      expect(saved.title, 'سبحان الله');
      expect(
        saved.voice,
        const ReminderVoice.spoken(
          text: 'سُبْحَانَ اللَّهِ',
          sound: 'spoken_1',
        ),
      );
      expect(scheduler.voices.values, ['spoken_1']);
      expect(voices.sounds, {'spoken_1'});
    });

    testWidgets('a phone with no Arabic voice says so, and saves nothing', (
      tester,
    ) async {
      final repository = MemoryCustomRemindersRepository();
      await _open(tester, FakeReminderVoices(arabic: false), repository);
      await tester.enterText(find.byType(EditableText).first, 'ذكر');
      await tester.pumpAndSettle();
      await _tap(tester, find.text('قراءة النص'));
      await _tap(tester, find.text('حفظ التذكير'));
      expect(repository.reminders, isEmpty);
      expect(find.textContaining('ليس في هاتفك صوت عربي'), findsOneWidget);
    });

    testWidgets('a picked file shows its name and is the sound', (
      tester,
    ) async {
      final voices = FakeReminderVoices();
      final repository = MemoryCustomRemindersRepository();
      final scheduler = await _open(tester, voices, repository);
      await tester.enterText(find.byType(EditableText).first, 'ذكر');
      await tester.pumpAndSettle();
      await _tap(tester, find.text('ملف صوتي'));
      await _tap(tester, find.byKey(const ValueKey('reminderPickFile')));
      expect(find.text('تسبيح بصوتي'), findsOneWidget);
      await _tap(tester, find.text('حفظ التذكير'));
      expect(
        repository.reminders.single.voice,
        const ReminderVoice.file(name: 'تسبيح بصوتي', sound: 'picked'),
      );
      expect(scheduler.voices.values, ['picked']);
    });

    testWidgets('a sound only listened to is removed when the form is left', (
      tester,
    ) async {
      final voices = FakeReminderVoices();
      await _open(tester, voices, MemoryCustomRemindersRepository());
      await tester.enterText(find.byType(EditableText).first, 'ذكر');
      await tester.pumpAndSettle();
      await _tap(tester, find.text('قراءة النص'));
      await _tap(tester, find.byKey(const ValueKey('reminderListen')));
      expect(voices.sounds, isNotEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(voices.sounds, isEmpty);
    });

    testWidgets('a sound no longer on the phone falls back to its own', (
      tester,
    ) async {
      final repository = MemoryCustomRemindersRepository()
        ..reminders = [
          _reminder(
            voice: const ReminderVoice.file(name: 'ذكر', sound: 'gone'),
          ),
        ];
      final scheduler = await _open(
        tester,
        FakeReminderVoices(),
        repository,
        id: 'a',
      );
      expect(scheduler.scheduled, isNotEmpty);
      expect(scheduler.voices, isEmpty);
    });

    testWidgets('every so often saves the interval and counts it', (
      tester,
    ) async {
      final repository = MemoryCustomRemindersRepository();
      final scheduler = await _open(tester, FakeReminderVoices(), repository);
      await tester.enterText(find.byType(EditableText).first, 'ذكر');
      await tester.pumpAndSettle();
      await _tap(tester, find.text('كل فترة'));
      await tester.scrollUntilVisible(
        find.textContaining('عدد المرات في اليوم'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('١٥'), findsOneWidget);
      await _tap(tester, find.text('حفظ التذكير'));
      final saved = repository.reminders.single;
      expect((saved.every, saved.until, saved.times.single), (60, 1320, 480));
      expect(
        scheduler.scheduled.values.where((notice) => notice.title == 'ذكر'),
        hasLength(15),
      );
    });

    testWidgets('the choice survives scrolling away from it', (tester) async {
      final voices = FakeReminderVoices();
      final repository = MemoryCustomRemindersRepository()
        ..reminders = [
          _reminder(times: const [60, 120, 180, 240, 300, 360]),
        ];
      await _open(
        tester,
        voices,
        repository,
        id: 'a',
        size: const Size(390, 500),
      );
      await _tap(tester, find.text('ملف صوتي'));
      await _tap(tester, find.byKey(const ValueKey('reminderPickFile')));
      final scrollable = find.byType(Scrollable).first;
      await tester.drag(scrollable, const Offset(0, 3000));
      await tester.pumpAndSettle();
      expect(find.text('تسبيح بصوتي'), findsNothing);
      expect(voices.sounds, {'picked'});
      await _tap(tester, find.text('حفظ التذكير'));
      expect(repository.reminders.single.voice?.sound, 'picked');
    });

    testWidgets('a spoken sound lost from the phone is made again on saving', (
      tester,
    ) async {
      final voices = FakeReminderVoices();
      final repository = MemoryCustomRemindersRepository()
        ..reminders = [
          _reminder(
            voice: const ReminderVoice.spoken(
              text: 'سبحان الله',
              sound: 'gone',
            ),
          ),
        ];
      await _open(tester, voices, repository, id: 'a');
      await _tap(tester, find.text('حفظ التذكير'));
      expect(repository.reminders.single.voice?.sound, 'spoken_1');
    });

    testWidgets('the list says how often one comes', (tester) async {
      await pumpAdhkarApp(
        tester,
        at: AppRoute.reminders.path,
        customReminders: MemoryCustomRemindersRepository()
          ..reminders = [_reminder(every: 30, until: 1320)],
        overrides: [
          reminderVoicesProvider.overrideWithValue(FakeReminderVoices()),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('كل نصف ساعة، من'), findsOneWidget);
    });

    testWidgets('an iPhone is not asked for more than its share', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final repository = MemoryCustomRemindersRepository()
        ..reminders = [
          const CustomReminder(
            id: 'b',
            title: 'آخر',
            times: [0],
            every: 60,
            until: 1320,
          ),
        ];
      await _open(tester, FakeReminderVoices(), repository);
      await tester.enterText(find.byType(EditableText).first, 'ذكر');
      await tester.pumpAndSettle();
      await _tap(tester, find.text('كل فترة'));
      await _tap(tester, find.text('حفظ التذكير'));
      expect(repository.reminders, hasLength(1));
      expect(find.textContaining('الآيفون يحتفظ'), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });

    for (final (name, locale, size, scale, theme) in [
      ('compact, large text', 'ar', const Size(320, 640), 2.0, null),
      ('English, medium', 'en', const Size(700, 900), 1.0, null),
      ('dark, expanded', 'ar', const Size(1100, 800), 1.0, AppTheme.dark),
    ]) {
      testWidgets('fits: $name', (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        await _open(
          tester,
          FakeReminderVoices(),
          MemoryCustomRemindersRepository()
            ..reminders = [
              _reminder(
                every: 60,
                until: 1320,
                voice: const ReminderVoice.file(
                  name: 'ملف صوتي باسم طويل جدًا لا يسعه سطر واحد أبدًا',
                  sound: 'picked',
                ),
              ),
            ],
          id: 'a',
          locale: locale,
          size: size,
          textScale: scale,
          theme: theme,
        );
        final scrollable = find.byType(Scrollable).first;
        for (var i = 0; i < 8; i++) {
          await tester.drag(scrollable, const Offset(0, -400));
          await tester.pumpAndSettle();
          final error = tester.takeException();
          if (error != null) debugPrint((error as FlutterError).toStringDeep());
          expect(error, isNull);
        }
        debugDefaultTargetPlatformOverride = null;
      });
    }
  });
}
