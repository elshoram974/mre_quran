import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/quran_app.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/features/mushaf/presentation/mushaf_page.dart';
import 'package:mre_quran/features/settings/presentation/settings_page.dart';
import 'package:mre_quran/features/bookmarks/application/bookmarks_provider.dart';
import 'package:mre_quran/features/mushaf/application/reading_position_provider.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/startup/application/startup_providers.dart';

import '../helpers/fake_quran_metadata_source.dart';
import '../helpers/fake_quran_text_source.dart';
import '../helpers/memory_bookmarks_repository.dart';
import '../helpers/memory_last_tab_repository.dart';
import '../helpers/memory_reading_position_repository.dart';
import '../helpers/memory_settings_repository.dart';

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  bool reduceMotion = false,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final repository = MemorySettingsRepository();
  repository.settings = repository.settings.copyWith(
    reduceMotion: reduceMotion,
  );
  final container = ProviderContainer(
    overrides: [
      settingsRepositoryProvider.overrideWithValue(repository),
      lastTabRepositoryProvider.overrideWithValue(MemoryLastTabRepository()),
      initialLocationProvider.overrideWithValue('/settings'),
      quranMetadataSourceProvider.overrideWithValue(FakeQuranMetadataSource()),
      readingPositionRepositoryProvider.overrideWithValue(
        MemoryReadingPositionRepository(),
      ),
      quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
      bookmarksRepositoryProvider.overrideWithValue(
        MemoryBookmarksRepository(),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const QuranApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

MaterialApp _app(WidgetTester tester) =>
    tester.widget<MaterialApp>(find.byType(MaterialApp));

void main() {
  testWidgets('a setting the app is not built from leaves it alone', (
    tester,
  ) async {
    final container = await _pump(tester);
    final app = _app(tester);
    final settings = container.read(settingsProvider).requireValue;
    await container
        .read(settingsProvider.notifier)
        .save(settings.copyWith(readerFontScale: 1.3));
    await tester.pump();
    expect(identical(_app(tester), app), isTrue);
    // A theme change does rebuild it.
    await container
        .read(settingsProvider.notifier)
        .save(settings.copyWith(localeCode: 'en'));
    await tester.pump();
    expect(identical(_app(tester), app), isFalse);
  });

  testWidgets('the keyboard coming up leaves the app alone', (tester) async {
    await _pump(tester);
    final app = _app(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    expect(identical(_app(tester), app), isTrue);
  });

  testWidgets('reduced motion stops the theme cross-fade and every animation '
      'below the app', (tester) async {
    await _pump(tester, reduceMotion: true);
    expect(_app(tester).themeAnimationStyle, AnimationStyle.noAnimation);
    final context = tester.element(find.byType(Scaffold).first);
    expect(MediaQuery.disableAnimationsOf(context), isTrue);
  });

  testWidgets('the theme cross-fades when motion is not reduced', (
    tester,
  ) async {
    await _pump(tester);
    expect(_app(tester).themeAnimationStyle, isNull);
    final context = tester.element(find.byType(Scaffold).first);
    expect(MediaQuery.disableAnimationsOf(context), isFalse);
  });

  for (final link in ['/no-such-page', 'mrequran://mre-quran/old-widget']) {
    testWidgets('an unknown link ($link) opens the Mushaf, not an error page', (
      tester,
    ) async {
      final container = await _pump(tester);
      expect(find.byType(SettingsPage), findsOneWidget);
      container.read(routerProvider).go(link);
      await tester.pumpAndSettle();
      expect(find.byType(MushafPage), findsOneWidget);
      expect(find.textContaining('Page Not Found'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
