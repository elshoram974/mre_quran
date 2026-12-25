import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/adhkar/presentation/adhkar_complete_card.dart';
import 'package:mre_quran/features/adhkar/presentation/collection_card.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/adhkar/application/adhkar_providers.dart';
import 'package:mre_quran/features/adhkar/application/adhkar_widget_sync.dart';
import 'package:mre_quran/features/adhkar/domain/adhkar_collection.dart';
import 'package:mre_quran/features/adhkar/domain/adhkar_progress.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';

import '../../helpers/adhkar_app.dart';
import '../../helpers/adhkar_fixtures.dart';

final _catalog = fixtureCatalogWithSleep();
AdhkarCollection _list(String id) => _catalog.byId(id)!;
DateTime _at(int hour, {int day = 8}) => DateTime(2026, 10, day, hour);

ProviderContainer _container(
  MemoryAdhkarProgressRepository repository,
  DateTime Function() clock,
) {
  final container = ProviderContainer(
    overrides: [
      adhkarSourceProvider.overrideWithValue(FakeAdhkarSource(_catalog)),
      adhkarProgressRepositoryProvider.overrideWithValue(repository),
      clockProvider.overrideWithValue(clock),
      prayerDayProvider.overrideWithValue(null),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('finishing a list', () {
    test('sets every dhikr to its full count and stamps the list', () {
      final morning = _list('morning');
      final progress = const AdhkarProgress(day: '2026-10-08')
          .finish(morning, now: _at(9));
      for (final entry in morning.entries) {
        expect(progress.isDone(morning, entry), isTrue);
        expect(progress.countOf(morning, entry), entry.repeat);
      }
      expect(progress.isComplete(morning), isTrue);
      expect(progress.touched['morning'], _at(9).millisecondsSinceEpoch);
      expect(progress.isComplete(_list('evening')), isFalse);
    });

    test('keeps what was already said in other lists and never lowers', () {
      final morning = _list('morning');
      final evening = _list('evening');
      final started = const AdhkarProgress(day: '2026-10-08')
          .increment(evening, evening.entries.first, now: _at(8));
      final finished = started.finish(morning, now: _at(9));
      expect(finished.countOf(evening, evening.entries.first), 1);
      expect(finished.finish(morning, now: _at(10)).counts, finished.counts);
    });

    test('start over after finishing brings the list back to zero', () {
      final morning = _list('morning');
      final reset = const AdhkarProgress(day: '2026-10-08')
          .finish(morning, now: _at(9))
          .reset(morning);
      expect(reset.isComplete(morning), isFalse);
      expect(reset.counts, isEmpty);
    });

    test('is saved, and a new day starts from zero', () async {
      final repository = MemoryAdhkarProgressRepository();
      var now = _at(9);
      final container = _container(repository, () => now);
      await container.read(adhkarCatalogProvider.future);
      await container.read(adhkarProgressProvider.future);
      await container
          .read(adhkarProgressProvider.notifier)
          .finish(_list('morning'));
      expect(repository.saved!.isComplete(_list('morning')), isTrue);

      // The next morning the saved day is not today's: nothing is done.
      now = _at(9, day: 9);
      container.read(tickingNowProvider.notifier).refresh();
      expect(container.read(suggestedCollectionProvider)!.id, 'morning');
      expect(
        container.read(collectionProgressProvider(_list('morning'))).complete,
        isFalse,
      );
      expect(
        AdhkarProgress.fromJson(
          repository.saved!.toJson(),
          day: '2026-10-09',
        ).counts,
        isEmpty,
      );
    });
  });

  group('the suggestion', () {
    test('moves past a finished list, in order of nearness in time', () {
      final catalog = _catalog;
      bool done(Set<String> ids, AdhkarCollection c) => ids.contains(c.id);
      AdhkarCollection? pick(int hour, Set<String> ids) =>
          catalog.suggestedOpen(now: _at(hour), isDone: (c) => done(ids, c));
      expect(pick(9, {})!.id, 'morning');
      expect(pick(9, {'morning'})!.id, 'evening');
      expect(pick(9, {'morning', 'evening'})!.id, 'sleep');
      expect(pick(9, {'morning', 'evening', 'sleep'}), isNull);
      expect(pick(20, {'evening'})!.id, 'sleep');
    });

    test('by the prayer times, the same rule applies', () {
      final day = (fajr: _at(5), dhuhr: _at(12), isha: _at(19));
      AdhkarCollection? pick(DateTime now, Set<String> ids) =>
          _catalog.suggestedOpen(
            now: now,
            fajr: day.fajr,
            dhuhr: day.dhuhr,
            isha: day.isha,
            isDone: (c) => ids.contains(c.id),
          );
      expect(pick(_at(8), {})!.id, 'morning');
      expect(pick(_at(8), {'morning'})!.id, 'evening');
      expect(pick(_at(21), {'sleep'})!.id, 'evening');
    });

    test('an empty catalog suggests nothing', () {
      expect(
        const AdhkarCatalog([]).suggestedOpen(now: _at(9), isDone: (_) => true),
        isNull,
      );
    });

    test('the provider follows a finish at once, then a new day', () async {
      final repository = MemoryAdhkarProgressRepository();
      var now = _at(9);
      final container = _container(repository, () => now);
      await container.read(adhkarCatalogProvider.future);
      await container.read(adhkarProgressProvider.future);
      expect(container.read(suggestedCollectionProvider)!.id, 'morning');

      await container
          .read(adhkarProgressProvider.notifier)
          .finish(_list('morning'));
      expect(container.read(suggestedCollectionProvider)!.id, 'evening');

      for (final id in ['evening', 'sleep']) {
        await container.read(adhkarProgressProvider.notifier).finish(_list(id));
      }
      expect(container.read(suggestedCollectionProvider), isNull);
      expect(
        container.read(adhkarWidgetTargetProvider),
        const AdhkarWidgetTarget.allDone(),
      );

      now = _at(9, day: 9);
      container.read(tickingNowProvider.notifier).refresh();
      expect(container.read(suggestedCollectionProvider)!.id, 'morning');
    });
  });

  group('what the home widget receives', () {
    Future<ProviderContainer> start() async {
      final container = _container(
        MemoryAdhkarProgressRepository(),
        () => _at(9),
      );
      await container.read(adhkarCatalogProvider.future);
      await container.read(adhkarProgressProvider.future);
      return container;
    }

    test(
      'a fresh list: entries as the app counts them, an empty bar',
      () async {
        final container = await start();
        final target = container.read(adhkarWidgetTargetProvider)!;
        expect(target.collection!.id, 'morning');
        expect(target.resuming, isFalse);
        expect((target.doneEntries, target.totalEntries), (0, 2));
        expect(target.fraction, 0);
      },
    );

    test(
      'the bar is repeats said over repeats needed, the text is entries',
      () async {
        final container = await start();
        final morning = _list('morning');
        final notifier = container.read(adhkarProgressProvider.notifier);
        await notifier.increment(morning, morning.entries[0]);
        await notifier.increment(morning, morning.entries[1]);
        final target = container.read(adhkarWidgetTargetProvider)!;
        expect(target.resuming, isTrue);
        expect((target.doneEntries, target.totalEntries), (1, 2));
        expect(target.fraction, 2 / 4);
        final data = AdhkarWidgetData.forTarget(
          target,
          language: 'ar',
          arabicDigits: true,
        );
        expect(data.progressLabel, '١ من ٢');
        expect(data.toMap()['fraction'], 0.5);
        expect(data.rtl, isTrue);
      },
    );

    test('a finished list is not shown again: the next one is', () async {
      final container = await start();
      await container
          .read(adhkarProgressProvider.notifier)
          .finish(_list('morning'));
      final target = container.read(adhkarWidgetTargetProvider)!;
      expect(target.collection!.id, 'evening');
      expect(target.fraction, 0);
    });

    test(
      'with everything done the widget says so and its bar is full',
      () async {
        final container = await start();
        for (final id in ['morning', 'evening', 'sleep']) {
          await container
              .read(adhkarProgressProvider.notifier)
              .finish(_list(id));
        }
        final data = AdhkarWidgetData.forTarget(
          container.read(adhkarWidgetTargetProvider)!,
          language: 'en',
          arabicDigits: false,
        );
        expect(data.title, "Today's adhkar are done");
        expect(data.fraction, 1);
        expect(data.rtl, isFalse);
        expect(data.payload, 'adhkar-home');
      },
    );

    test('a new day empties the bar', () async {
      var now = _at(9);
      final container = _container(MemoryAdhkarProgressRepository(), () => now);
      await container.read(adhkarCatalogProvider.future);
      await container.read(adhkarProgressProvider.future);
      await container
          .read(adhkarProgressProvider.notifier)
          .finish(_list('morning'));
      now = _at(9, day: 9);
      container.read(tickingNowProvider.notifier).refresh();
      final target = container.read(adhkarWidgetTargetProvider)!;
      expect(target.collection!.id, 'morning');
      expect(target.fraction, 0);
    });
  });

  group('the finish button', () {
    Finder suggestedTitle(String title) => find.descendant(
      of: find.byType(CollectionCard).first,
      matching: find.text(title),
    );

    testWidgets('Arabic: finishes the list, and the suggestion moves on', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpAdhkarApp(tester, catalog: fixtureCatalogWithSleep());
      expect(suggestedTitle('أذكار الصباح'), findsOneWidget);
      await tapVisible(tester, find.text('ابدأ'));
      await tester.pumpAndSettle();
      final button = find.widgetWithText(TextButton, 'اعتبارها مقروءة كلها');
      expect(button, findsOneWidget);
      expect(
        tester.getSemantics(button),
        matchesSemantics(
          label: 'اعتبارها مقروءة كلها',
          isButton: true,
          isEnabled: true,
          isFocusable: true,
          hasEnabledState: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(AdhkarCompleteCard), findsOneWidget);
      expect(button, findsNothing);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(suggestedTitle('أذكار الصباح'), findsNothing);
      expect(suggestedTitle('أذكار المساء'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('English, dark, large text: finishing the last list shows '
        'the done state', (tester) async {
      await pumpAdhkarApp(
        tester,
        locale: 'en',
        size: const Size(320, 640),
        textScale: 2,
        theme: AppTheme.dark,
        catalog: fixtureCatalog(),
      );
      for (final title in ['Morning adhkar', 'Evening adhkar']) {
        await scrollToFind(tester, find.byType(CollectionCard));
        expect(suggestedTitle(title), findsOneWidget);
        await tapVisible(tester, find.text('Start').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Mark all as read'));
        await tester.pumpAndSettle();
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
      }
      await scrollToFind(tester, find.text("Today's adhkar are done"));
      expect(find.byType(CollectionCard), findsNothing);
      expect(find.text("Today's adhkar are done"), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the session page has it too', (tester) async {
      await pumpAdhkarApp(
        tester,
        at: AppRoute.adhkarSessionPath('morning'),
        catalog: fixtureCatalogWithSleep(),
      );
      await tester.tap(find.text('اعتبارها مقروءة كلها'));
      await tester.pumpAndSettle();
      expect(find.byType(AdhkarCompleteCard), findsOneWidget);
      expect(find.text('اعتبارها مقروءة كلها'), findsNothing);
    });
  });
}
