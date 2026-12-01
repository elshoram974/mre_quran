import 'dart:io';

import 'package:flutter/rendering.dart' show RenderAnimatedOpacity;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_fields/mre_fields.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/features/mushaf/application/reader_immersive_provider.dart';
import 'package:mre_quran/features/mushaf/application/reading_position_provider.dart';
import 'package:mre_quran/features/mushaf/presentation/mushaf_page_furniture.dart';
import 'package:mre_quran/features/mushaf/presentation/reader_page_labels.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_parser.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/memory_reading_position_repository.dart';
import '../../helpers/memory_settings_repository.dart';

void main() {
  final metadata = QuranMetadataParser.parse(
    File('assets/quran/quran-data.xml').readAsStringSync(),
  );

  testWidgets('a page chosen after the labels went away is still gone to', (
    tester,
  ) async {
    final position = MemoryReadingPositionRepository()..page = 10;
    final container = ProviderContainer(
      overrides: [
        readingPositionRepositoryProvider.overrideWithValue(position),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(readingPositionProvider.future);
    // The labels show while the bars are put away.
    container.read(readerImmersiveProvider.notifier).hide();
    final shown = ValueNotifier(true);
    addTearDown(shown.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: shown,
              builder: (context, labels, _) => labels
                  ? ReaderPageLabels(metadata: metadata, page: 10)
                  : const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (widget) => widget is MushafPageLabel && widget.tooltip == 'Go to page',
      ),
    );
    await tester.pumpAndSettle();

    // The page the labels belong to gives way (a turn, or the printed page
    // replacing its text) while the sheet is open.
    shown.value = false;
    await tester.pump();
    expect(find.byType(ReaderPageLabels), findsNothing);

    final input = find.descendant(
      of: find.byType(MRETextField),
      matching: find.byType(TextField),
    );
    await tester.enterText(input, '20');
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(container.read(readingPositionProvider).value, 20);
    expect(position.page, 20);
  });

  testWidgets('with animations off, the labels come and go at once', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: ReaderPageLabels(metadata: metadata, page: 10),
            ),
          ),
        ),
      ),
    );
    double opacity() => tester
        .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
        .map((fade) => fade.opacity)
        .reduce((a, b) => a == b ? a : double.nan);
    Finder juz() => find.descendant(
      of: find.byType(MushafPageHeader),
      matching: find.byType(MushafPageLabel),
    );
    // The bars show: the labels are aside.
    expect(opacity(), 0);
    expect(juz().hitTestable(), findsNothing);
    container.read(readerImmersiveProvider.notifier).hide();
    await tester.pump();
    expect(opacity(), 1);
    expect(
      tester
          .renderObject<RenderAnimatedOpacity>(
            find.byType(AnimatedOpacity).first,
          )
          .opacity
          .value,
      1,
    );
    expect(juz().hitTestable(), findsWidgets);
  });

  testWidgets('the page number stands bare at the footer\'s centre, and '
      'the surah\'s name leads the header', (tester) async {
    final container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository()
            ..settings = const AppSettings(readerMode: ReaderMode.text),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(settingsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: Scaffold(body: ReaderPageLabels(metadata: metadata, page: 10)),
        ),
      ),
    );
    final footer = find.byType(MushafPageFooter);
    final number = find.descendant(
      of: footer,
      matching: find.byWidgetPredicate(
        (widget) => widget is MushafPageLabel && widget.label == '١٠',
      ),
    );
    expect(
      tester.getCenter(number).dx,
      closeTo(tester.getCenter(footer).dx, 0.5),
    );
    final header = tester.widget<MushafPageHeader>(
      find.byType(MushafPageHeader),
    );
    expect(header.surah.primary, isTrue);
    expect(header.juz.primary, isFalse);
  });

  testWidgets('the hizb is told only on a page where a quarter begins', (
    tester,
  ) async {
    Future<MushafHeaderItem?> hizbOf(int page) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsRepositoryProvider.overrideWithValue(
              MemorySettingsRepository(),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: Scaffold(
              body: ReaderPageLabels(
                key: ValueKey(page),
                metadata: metadata,
                page: page,
              ),
            ),
          ),
        ),
      );
      return tester
          .widget<MushafPageHeader>(find.byType(MushafPageHeader))
          .hizb;
    }

    for (var page = 2; page <= 30; page++) {
      final begins =
          metadata.quarterOfPage(page - 1).rub !=
          metadata.quarterOfPage(page).rub;
      final hizb = await hizbOf(page);
      expect(hizb != null, begins, reason: 'page $page');
      if (hizb != null) expect(hizb.marked, isTrue);
    }
    expect(await hizbOf(1), isNotNull);
  });
}
