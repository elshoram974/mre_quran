import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/widgets/app_prompt.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_inert.dart';
import 'package:mre_quran/core/widgets/app_group_card.dart';
import 'package:mre_quran/core/widgets/app_section_header.dart';
import 'package:mre_quran/core/widgets/app_shimmer.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/reminders/domain/custom_reminder.dart';

import '../../helpers/adhkar_app.dart';
import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/memory_custom_reminders_repository.dart';
import '../../helpers/memory_fasting_repository.dart';

CustomReminder _saved({
  String id = 'a',
  String title = 'الدواء',
  List<int> times = const [480],
  ReminderRepeat repeat = ReminderRepeat.daily,
  Set<int> weekdays = const {},
  int dayOfMonth = 1,
  bool enabled = true,
}) => CustomReminder(
  id: id,
  title: title,
  times: times,
  repeat: repeat,
  weekdays: weekdays,
  dayOfMonth: dayOfMonth,
  enabled: enabled,
);

/// Opens the reminders page from the adhkar tab.
Future<void> _openPage(WidgetTester tester) async {
  await tapVisible(tester, find.text('التذكيرات'));
  await tester.pumpAndSettle();
}

Future<void> _tapAdd(WidgetTester tester) async {
  await tester.tap(find.text('إضافة تذكير'));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, int field, String text) async {
  await tester.enterText(find.byType(EditableText).at(field), text);
  await tester.pump();
}

Future<void> _tapChip(WidgetTester tester, String day) async {
  final chip = find.widgetWithText(FilterChip, day);
  await tester.ensureVisible(chip);
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) async {
  final button = find.text('حفظ التذكير');
  await tester.scrollUntilVisible(
    button,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  group('while the reminders are read', () {
    testWidgets('a new reminder\'s form is drawn at once, inert, and comes '
        'alive', (tester) async {
      final gate = Completer<void>();
      final repository = MemoryCustomRemindersRepository()..hold = gate.future;
      await pumpAdhkarApp(
        tester,
        at: AppRoute.reminderEditPath(null),
        customReminders: repository,
        hold: gate.future,
      );
      expect(find.byType(AppShimmer), findsNothing);
      expect(find.text('تذكير جديد'), findsOneWidget);
      expect(find.text('حفظ التذكير'), findsOneWidget);
      final inert = find.byType(AppInert);
      expect(tester.widget<AppInert>(inert).inert, isTrue);
      final save = tester.getRect(find.text('حفظ التذكير'));
      await tester.pump(AppTokens.loaderDelay);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.widget<AppInert>(inert).inert, isFalse);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(tester.getRect(find.text('حفظ التذكير')), save);
    });

    testWidgets('a reminder being changed opens on it once read: English, '
        'dark, large text', (tester) async {
      final gate = Completer<void>();
      final repository = MemoryCustomRemindersRepository()
        ..reminders = [_saved(title: 'Medicine')]
        ..hold = gate.future;
      await pumpAdhkarApp(
        tester,
        at: AppRoute.reminderEditPath('a'),
        customReminders: repository,
        locale: 'en',
        theme: AppTheme.dark,
        textScale: 2,
        hold: gate.future,
      );
      expect(find.byType(AppShimmer), findsNothing);
      expect(find.text('Edit the reminder'), findsOneWidget);
      expect(find.text('Medicine'), findsNothing);
      expect(tester.widget<AppInert>(find.byType(AppInert)).inert, isTrue);
      expect(tester.takeException(), isNull);

      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.widget<AppInert>(find.byType(AppInert)).inert, isFalse);
      expect(find.text('Medicine'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('while the reminders kept are read', () {
    testWidgets('the reminders page is drawn at once, inert, with the bar\'s '
        'loader, and comes alive', (tester) async {
      final gate = Completer<void>();
      await pumpAdhkarApp(
        tester,
        at: AppRoute.reminders.path,
        reminders: MemoryRemindersRepository()..hold = gate.future,
      );
      final inert = find.byType(AppInert);
      expect(tester.widget<AppInert>(inert).inert, isTrue);
      expect(find.byType(AppShimmer), findsNothing);
      await tester.pump(AppTokens.loaderDelay);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      final add = tester.getRect(find.text('إضافة تذكير'));
      // A tap while it waits opens nothing.
      await tester.tap(find.text('إضافة تذكير'), warnIfMissed: false);
      await tester.pump();
      expect(find.text('تذكير جديد'), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.widget<AppInert>(inert).inert, isFalse);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(tester.getRect(find.text('إضافة تذكير')), add);
      expect(tester.takeException(), isNull);
    });
  });

  group('the list', () {
    testWidgets('with none made, it says what to do and offers to add', (
      tester,
    ) async {
      await pumpAdhkarApp(tester);
      await _openPage(tester);
      expect(find.text('تذكيراتي'), findsOneWidget);
      expect(find.textContaining('لم تضف تذكيرًا بعد'), findsOneWidget);
      expect(find.text('إضافة تذكير'), findsOneWidget);
    });

    testWidgets('each one says when it comes, and a switched-off one says '
        'it is off', (tester) async {
      final repository = MemoryCustomRemindersRepository()
        ..reminders = [
          _saved(times: const [480, 1260]),
          _saved(
            id: 'b',
            title: 'ورد القرآن',
            repeat: ReminderRepeat.weekly,
            weekdays: const {DateTime.monday, DateTime.thursday},
            enabled: false,
          ),
          _saved(
            id: 'c',
            title: 'صلة الرحم',
            repeat: ReminderRepeat.monthly,
            dayOfMonth: 15,
          ),
        ];
      await pumpAdhkarApp(tester, customReminders: repository);
      await _openPage(tester);
      expect(find.text('الدواء'), findsOneWidget);
      expect(find.textContaining('كل يوم · ٨:٠٠'), findsOneWidget);
      expect(find.textContaining('٩:٠٠'), findsWidgets);
      expect(find.textContaining('كل الاثنين، الخميس'), findsOneWidget);
      expect(find.textContaining('متوقف · '), findsOneWidget);
      expect(find.textContaining('يوم ١٥ من كل شهر'), findsOneWidget);
    });

    testWidgets('the switch turns one off and on without opening it', (
      tester,
    ) async {
      final repository = MemoryCustomRemindersRepository()
        ..reminders = [_saved()];
      // No weekly reminder, so what is scheduled is this one alone.
      final scheduler = await pumpAdhkarApp(
        tester,
        customReminders: repository,
        weeklyReminders: const [],
      );
      await _openPage(tester);
      await tester.pumpAndSettle();
      expect(scheduler.scheduled, isNotEmpty);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(repository.reminders.single.enabled, isFalse);
      expect(scheduler.scheduled, isEmpty);
      expect(find.text('تعديل التذكير'), findsNothing);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(repository.reminders.single.enabled, isTrue);
      expect(scheduler.scheduled, isNotEmpty);
    });
  });

  group('making one', () {
    testWidgets('a title is enough: it comes every day at nine', (
      tester,
    ) async {
      final repository = MemoryCustomRemindersRepository();
      // No weekly reminder, so what is scheduled is this one alone.
      final scheduler = await pumpAdhkarApp(
        tester,
        customReminders: repository,
        weeklyReminders: const [],
      );
      await _openPage(tester);
      await _tapAdd(tester);
      expect(find.text('تذكير جديد'), findsOneWidget);
      // Nothing to say about when until it has a title.
      expect(find.textContaining('أول تذكير'), findsNothing);
      await _type(tester, 0, 'الدواء');
      // Told when it will first come, before saving.
      expect(find.textContaining('أول تذكير'), findsOneWidget);
      await _save(tester);
      expect(find.text('تذكير جديد'), findsNothing);
      expect(repository.reminders.single.title, 'الدواء');
      expect(repository.reminders.single.times, [540]);
      expect(find.textContaining('كل يوم · ٩:٠٠'), findsOneWidget);
      expect(scheduler.scheduled, hasLength(1));
    });

    testWidgets('without a title it is not saved, and says why', (
      tester,
    ) async {
      final repository = MemoryCustomRemindersRepository();
      await pumpAdhkarApp(tester, customReminders: repository);
      await _openPage(tester);
      await _tapAdd(tester);
      await _save(tester);
      expect(find.text('اكتب عنوانًا للتذكير.'), findsOneWidget);
      expect(find.text('تذكير جديد'), findsOneWidget);
      expect(repository.reminders, isEmpty);
    });

    testWidgets('weekly needs a day, and says so until one is chosen', (
      tester,
    ) async {
      final repository = MemoryCustomRemindersRepository();
      // No weekly reminder, so what is scheduled is this one alone.
      final scheduler = await pumpAdhkarApp(
        tester,
        customReminders: repository,
        weeklyReminders: const [],
      );
      await _openPage(tester);
      await _tapAdd(tester);
      await _type(tester, 0, 'ورد القرآن');
      await tester.tap(find.text('أسبوعيًا'));
      await tester.pumpAndSettle();
      expect(find.text('في أي الأيام؟'), findsOneWidget);
      await _save(tester);
      expect(find.text('اختر يومًا واحدًا على الأقل.'), findsOneWidget);
      expect(repository.reminders, isEmpty);

      await _tapChip(tester, 'الاثنين');
      await _tapChip(tester, 'الجمعة');
      await _save(tester);
      expect(repository.reminders.single.weekdays, {
        DateTime.monday,
        DateTime.friday,
      });
      expect(scheduler.weekdays.values.toSet(), {
        DateTime.monday,
        DateTime.friday,
      });
      expect(find.textContaining('كل الاثنين، الجمعة'), findsOneWidget);
    });

    testWidgets('monthly comes on the day chosen', (tester) async {
      final repository = MemoryCustomRemindersRepository();
      // No weekly reminder, so what is scheduled is this one alone.
      final scheduler = await pumpAdhkarApp(
        tester,
        customReminders: repository,
        weeklyReminders: const [],
      );
      await _openPage(tester);
      await _tapAdd(tester);
      await _type(tester, 0, 'القسط');
      await tester.tap(find.text('شهريًا'));
      await tester.pumpAndSettle();
      expect(find.text('في أي يوم من الشهر؟'), findsOneWidget);
      expect(find.textContaining('حتى ٢٨'), findsOneWidget);
      await _save(tester);
      expect(repository.reminders.single.repeat, ReminderRepeat.monthly);
      expect(scheduler.monthDays.values.single, 1);
      expect(find.textContaining('يوم ١ من كل شهر'), findsOneWidget);
    });

    testWidgets('without the notification permission it is kept, but off, '
        'and the page says why in red', (tester) async {
      final repository = MemoryCustomRemindersRepository();
      final scheduler = await pumpAdhkarApp(
        tester,
        customReminders: repository,
        allowNotifications: false,
        // No weekly reminder, so what is scheduled is this one alone.
        weeklyReminders: const [],
      );
      await _openPage(tester);
      await _tapAdd(tester);
      await _type(tester, 0, 'الدواء');
      await _save(tester);
      expect(repository.reminders.single.enabled, isFalse);
      expect(scheduler.scheduled, isEmpty);
      // Said in a dialog too, with the way to put it right.
      expect(find.byType(AppPrompt), findsOneWidget);
      await tester.tap(find.text('لاحقًا'));
      await tester.pumpAndSettle();
      expect(find.textContaining('الإشعارات مغلقة'), findsOneWidget);
      expect(find.textContaining('متوقف · '), findsOneWidget);
    });
  });

  group('changing one', () {
    testWidgets('opening it shows what it has, and saving keeps the changes', (
      tester,
    ) async {
      final repository = MemoryCustomRemindersRepository()
        ..reminders = [
          _saved(times: const [480, 1260]),
        ];
      // No weekly reminder, so what is scheduled is this one alone.
      final scheduler = await pumpAdhkarApp(
        tester,
        customReminders: repository,
        weeklyReminders: const [],
      );
      await _openPage(tester);
      await tester.tap(find.text('الدواء'));
      await tester.pumpAndSettle();
      expect(find.text('تعديل التذكير'), findsOneWidget);
      expect(find.text('الدواء'), findsWidgets);
      expect(find.byTooltip('حذف هذا الوقت'), findsNWidgets(2));
      // The second time goes.
      await tester.tap(find.byTooltip('حذف هذا الوقت').last);
      await tester.pumpAndSettle();
      expect(find.byTooltip('حذف هذا الوقت'), findsOneWidget);
      await _type(tester, 0, 'دواء الضغط');
      await _save(tester);
      expect(repository.reminders.single.title, 'دواء الضغط');
      expect(repository.reminders.single.times, [480]);
      expect(scheduler.scheduled, hasLength(1));
      expect(find.text('دواء الضغط'), findsOneWidget);
    });

    testWidgets('the last time cannot be taken away', (tester) async {
      final repository = MemoryCustomRemindersRepository()
        ..reminders = [_saved()];
      await pumpAdhkarApp(tester, customReminders: repository);
      await _openPage(tester);
      await tester.tap(find.text('الدواء'));
      await tester.pumpAndSettle();
      final remove = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.delete_outline),
      );
      expect(remove.onPressed, isNull);
    });

    testWidgets('deleting asks first, and takes it off the schedule', (
      tester,
    ) async {
      final repository = MemoryCustomRemindersRepository()
        ..reminders = [_saved()];
      // No weekly reminder, so what is scheduled is this one alone.
      final scheduler = await pumpAdhkarApp(
        tester,
        customReminders: repository,
        weeklyReminders: const [],
      );
      await _openPage(tester);
      await tester.tap(find.text('الدواء'));
      await tester.pumpAndSettle();
      final delete = find.text('حذف التذكير');
      await tester.scrollUntilVisible(
        delete,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(delete);
      await tester.pumpAndSettle();
      await tester.tap(delete);
      await tester.pumpAndSettle();
      expect(find.textContaining('تحذف تذكير «الدواء»؟'), findsOneWidget);
      // "No, keep it" is the main button.
      await tester.tap(find.text('لا، أبقِه'));
      await tester.pumpAndSettle();
      expect(repository.reminders, hasLength(1));
      await tester.tap(delete);
      await tester.pumpAndSettle();
      await tester.tap(find.text('نعم، احذفه'));
      await tester.pumpAndSettle();
      expect(repository.reminders, isEmpty);
      expect(scheduler.scheduled, isEmpty);
      expect(find.textContaining('لم تضف تذكيرًا بعد'), findsOneWidget);
    });
  });

  group('the sunnah fasts', () {
    testWidgets('are a group like their neighbours: a heading with its note, '
        'then one card holding the switches and the time', (tester) async {
      await pumpAdhkarApp(tester, fasting: MemoryFastingRepository());
      await _openPage(tester);
      await tapVisible(tester, find.text('ست من شوال'));
      await tester.pumpAndSettle();
      final heading = find.widgetWithText(AppSectionHeader, 'صيام السنة');
      await tester.scrollUntilVisible(
        find.text('وقت التذكير').last,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(heading, findsOneWidget);
      expect(
        find.descendant(of: heading, matching: find.textContaining('أم القرى')),
        findsOneWidget,
      );
      final card = find.ancestor(
        of: find.text('ست من شوال'),
        matching: find.byType(AppGroupCard),
      );
      expect(card, findsOneWidget);
      for (final row in ['الاثنين والخميس', 'يوم عرفة', 'وقت التذكير']) {
        expect(
          find.descendant(of: card, matching: find.text(row)),
          findsOneWidget,
          reason: row,
        );
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('a reminder\'s row', () {
    Finder switchOf(String title) => find.descendant(
      of: find.ancestor(of: find.text(title), matching: find.byType(ListTile)),
      matching: find.byType(Switch),
    );

    testWidgets('starts folded, opens on a tap without switching, and follows '
        'its switch', (tester) async {
      final fasting = MemoryFastingRepository();
      await pumpAdhkarApp(tester, fasting: fasting);
      await _openPage(tester);
      const title = 'ست من شوال';
      await scrollToFind(tester, find.text(title));
      await tester.ensureVisible(find.text(title));
      await tester.pumpAndSettle();
      final time = find.text('وقت التذكير');
      final before = fasting.settings.fasts;
      expect(time, findsNothing);

      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(time, findsOneWidget);
      expect(fasting.settings.fasts, before);

      await tester.tap(switchOf(title));
      await tester.pumpAndSettle();
      expect(fasting.settings.fasts, isNot(before));
      expect(time, findsNothing);

      await tapVisible(tester, switchOf(title));
      await tester.pumpAndSettle();
      expect(fasting.settings.fasts, before);
      expect(time, findsOneWidget);
    });

    testWidgets('is folded again when the page is opened again', (
      tester,
    ) async {
      await pumpAdhkarApp(tester, fasting: MemoryFastingRepository());
      await _openPage(tester);
      await tapVisible(tester, find.text('ست من شوال'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await _openPage(tester);
      await scrollToFind(tester, find.text('ست من شوال'));
      expect(find.text('وقت التذكير'), findsNothing);
    });
  });

  group('around the prayers', () {
    Future<void> pick(WidgetTester tester, String shown, String option) async {
      final field = find.text(shown).first;
      await tester.scrollUntilVisible(
        field,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(field);
      await tester.pumpAndSettle();
      final choice = find.text(option).last;
      await tester.ensureVisible(choice);
      await tester.pumpAndSettle();
      await tester.tap(choice);
      await tester.pumpAndSettle();
    }

    testWidgets('a new one can follow a prayer, and the list says so', (
      tester,
    ) async {
      final repository = MemoryCustomRemindersRepository();
      await pumpAdhkarApp(
        tester,
        customReminders: repository,
        weeklyReminders: const [],
      );
      await _openPage(tester);
      await _tapAdd(tester);
      await _type(tester, 0, 'أذكار المغرب');
      expect(find.text('الفجر'), findsNothing);
      await pick(tester, 'في وقت ثابت', 'مرتبط بصلاة');
      // The fixed times are not asked for while it follows a prayer, and a
      // day of the month has no prayer.
      expect(find.text('أضف وقتًا'), findsNothing);
      expect(find.text('شهريًا'), findsNothing);
      await pick(tester, 'الفجر', 'المغرب');
      await pick(tester, 'عند الصلاة', 'قبل ١٠ دقائق');
      await _save(tester);
      final saved = repository.reminders.single;
      expect(saved.prayer, DailyPrayer.maghrib);
      expect(saved.offset, -10);
      expect(find.textContaining('كل يوم · قبل المغرب بـ ١٠ دقائق'), findsOne);
    });

    testWidgets('one saved with fixed times opens as fixed, and a prayer one '
        'opens on its prayer, in English', (tester) async {
      final repository = MemoryCustomRemindersRepository()
        ..reminders = [
          _saved(title: 'fixed'),
          const CustomReminder(
            id: 'b',
            title: 'tied',
            times: [540],
            repeat: ReminderRepeat.weekly,
            weekdays: {DateTime.friday},
            prayer: DailyPrayer.fajr,
            offset: 30,
          ),
        ];
      await pumpAdhkarApp(
        tester,
        locale: 'en',
        customReminders: repository,
        weeklyReminders: const [],
      );
      await tapVisible(tester, find.text('Reminders'));
      await tester.pumpAndSettle();
      expect(find.textContaining('٨:٠٠'), findsOneWidget);
      expect(
        find.textContaining('Every Friday · ٣٠ minutes after Fajr'),
        findsOne,
      );
      await tester.tap(find.text('tied'));
      await tester.pumpAndSettle();
      expect(find.text('Tied to a prayer'), findsOneWidget);
      expect(find.text('Fajr'), findsOneWidget);
      expect(find.text('٣٠ minutes after'), findsOneWidget);
      expect(find.text('Add a time'), findsNothing);
    });

    for (final (name, size, scale, locale, theme) in [
      ('compact, large text', const Size(320, 640), 2.0, 'ar', null),
      ('English, dark', const Size(390, 844), 1.0, 'en', AppTheme.dark),
      ('expanded', const Size(1100, 800), 1.0, 'ar', null),
    ]) {
      testWidgets('the form of one that follows a prayer fits: $name', (
        tester,
      ) async {
        final repository = MemoryCustomRemindersRepository()
          ..reminders = [
            const CustomReminder(
              id: 'b',
              title: 'ورد بعد الفجر',
              times: [540],
              repeat: ReminderRepeat.weekly,
              weekdays: {1, 2, 3, 4, 5, 6, 7},
              prayer: DailyPrayer.isha,
              offset: -120,
            ),
          ];
        await pumpAdhkarApp(
          tester,
          size: size,
          textScale: scale,
          locale: locale,
          theme: theme,
          customReminders: repository,
        );
        final entry = find.text(locale == 'ar' ? 'التذكيرات' : 'Reminders');
        await tester.scrollUntilVisible(
          entry,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tapVisible(tester, entry);
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('ورد بعد الفجر'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.text(locale == 'ar' ? 'حفظ التذكير' : 'Save the reminder'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('layout', () {
    for (final (name, size, scale, locale, theme) in [
      ('compact, large text', const Size(320, 640), 2.0, 'ar', null),
      ('English, dark', const Size(390, 844), 1.0, 'en', AppTheme.dark),
      ('expanded', const Size(1100, 800), 1.0, 'ar', null),
    ]) {
      testWidgets('the list and the form fit: $name', (tester) async {
        final repository = MemoryCustomRemindersRepository()
          ..reminders = [
            _saved(
              title: 'ورد القرآن قبل النوم كل يوم',
              repeat: ReminderRepeat.weekly,
              weekdays: const {1, 2, 3, 4, 5},
              times: const [480, 1260],
            ),
          ];
        await pumpAdhkarApp(
          tester,
          size: size,
          textScale: scale,
          locale: locale,
          theme: theme,
          customReminders: repository,
        );
        final entry = find.text(locale == 'ar' ? 'التذكيرات' : 'Reminders');
        await tester.scrollUntilVisible(
          entry,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tapVisible(tester, entry);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.text('ورد القرآن قبل النوم كل يوم'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.text(locale == 'ar' ? 'حفظ التذكير' : 'Save the reminder'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
