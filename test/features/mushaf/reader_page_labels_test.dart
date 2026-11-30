import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_fields/mre_fields.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/features/mushaf/application/reader_immersive_provider.dart';
import 'package:mre_quran/features/mushaf/application/reading_position_provider.dart';
import 'package:mre_quran/features/mushaf/presentation/reader_bar.dart';
import 'package:mre_quran/features/mushaf/presentation/reader_page_labels.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_parser.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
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
        (widget) => widget is ReaderChip && widget.tooltip == 'Go to page',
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
}
