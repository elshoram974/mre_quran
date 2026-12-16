import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/qiraa.dart';
import 'package:mre_quran/features/recitation/presentation/recitation_picker_sheet.dart';

import '../../../helpers/recitation_bar_app.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Future<RecitationBarHarness> _open(
  WidgetTester tester, {
  Locale locale = const Locale('ar'),
  MushafEdition edition = MushafEditions.hafs,
  double textScale = 1,
  ThemeData? theme,
}) async {
  final h = await pumpRecitationBar(
    tester,
    locale: locale,
    edition: edition,
    textScale: textScale,
    theme: theme,
  );
  await tester.tap(
    find.byTooltip(
      locale.languageCode == 'ar' ? 'تغيير القارئ' : 'Change reciter',
    ),
  );
  await _settle(tester);
  return h;
}

void main() {
  const note = 'القراءة هنا للصوت فقط، المصحف كما هو';

  testWidgets('opens with the readings, the reciters and a tick', (
    tester,
  ) async {
    await _open(tester);
    expect(find.byType(ReciterPickerSheet), findsOneWidget);
    expect(find.text('حفص'), findsOneWidget);
    expect(find.text('ورش'), findsOneWidget);
    for (final reciter in RecitersCatalogue.of('hafs')) {
      final (name, _) = ReciterPickerSheet.splitName(reciter.name('ar'));
      expect(find.text(name), findsWidgets, reason: name);
    }
    // The reciter in use is ticked, and only that one.
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    // The Mushaf and the listening reading agree: nothing to explain.
    expect(find.text(note), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the style in brackets is a quiet second line', (tester) async {
    await _open(tester);
    expect(find.text('مرتل'), findsWidgets);
    expect(find.text('مجوّد'), findsWidgets);
    expect(find.textContaining('('), findsNothing);
  });

  testWidgets('another reading changes the sound, never the Mushaf', (
    tester,
  ) async {
    final h = await _open(tester);
    await tester.tap(find.text('ورش'));
    await _settle(tester);
    expect(h.container.read(listeningQiraaProvider), Qiraa.warsh);
    expect(h.container.read(printedEditionProvider), MushafEditions.hafs);
    expect(h.prefs.prefs.qiraaOverride, 'warsh');
    expect(find.text(note), findsOneWidget);
    // The reciters of Warsh now.
    for (final reciter in RecitersCatalogue.of('warsh')) {
      expect(find.text(reciter.name('ar')), findsWidgets);
    }
    expect(find.text('مشاري راشد العفاسي'), findsNothing);
    // Back to the Mushaf's reading: follows it again, the note goes.
    await tester.tap(find.text('حفص'));
    await _settle(tester);
    expect(h.prefs.prefs.qiraaOverride, isNull);
    expect(find.text(note), findsNothing);
    expect(h.container.read(printedEditionProvider), MushafEditions.hafs);
  });

  testWidgets('a Warsh Mushaf listens in Warsh and says so when Hafs is '
      'chosen', (tester) async {
    final h = await _open(tester, edition: MushafEditions.warsh);
    expect(h.container.read(listeningQiraaProvider), Qiraa.warsh);
    expect(find.text(note), findsNothing);
    await tester.tap(find.text('حفص'));
    await _settle(tester);
    expect(find.text(note), findsOneWidget);
    expect(h.container.read(printedEditionProvider), MushafEditions.warsh);
  });

  testWidgets('choosing a reciter remembers it and closes the sheet', (
    tester,
  ) async {
    final h = await _open(tester);
    await tester.ensureVisible(find.text('ماهر المعيقلي'));
    await _settle(tester);
    await tester.tap(find.text('ماهر المعيقلي'));
    await _settle(tester);
    expect(find.byType(ReciterPickerSheet), findsNothing);
    expect(h.prefs.prefs.lastReciterByQiraa['hafs'], 'muaiqly');
    expect(h.state.status, RecitationStatus.idle);
    expect(find.text('ماهر المعيقلي'), findsOneWidget);
  });

  testWidgets('choosing a reciter while playing plays the ayah again in '
      'their voice', (tester) async {
    final h = await pumpRecitationBar(tester);
    await tester.tap(find.text('استمع'));
    await _settle(tester);
    expect(h.state.item!.reciter.id, 'alafasy');
    final before = h.engine.setCalls.length;
    await tester.tap(find.byTooltip('تغيير القارئ'));
    await _settle(tester);
    await tester.ensureVisible(find.text('ماهر المعيقلي'));
    await _settle(tester);
    await tester.tap(find.text('ماهر المعيقلي'));
    await _settle(tester);
    // Nothing is saved in that voice, so it says so first.
    await tester.tap(find.byKey(const ValueKey('voice-change')));
    await _settle(tester);
    expect(h.state.status, RecitationStatus.playing);
    expect(h.state.item!.reciter.id, 'muaiqly');
    expect(h.state.item!.ayah, 255);
    expect(h.engine.setCalls.length, greaterThan(before));
  });

  testWidgets('English LTR', (tester) async {
    await _open(tester, locale: const Locale('en'));
    expect(find.text('Hafs'), findsOneWidget);
    expect(find.text('Warsh'), findsOneWidget);
    expect(find.text('Reciter'), findsOneWidget);
    await tester.tap(find.text('Warsh'));
    await _settle(tester);
    expect(
      find.text(
        'The reading here is for the sound only, the Mushaf stays as it is',
      ),
      findsOneWidget,
    );
  });

  testWidgets('dark theme and large text (2.0) do not overflow', (
    tester,
  ) async {
    await _open(tester, textScale: 2, theme: AppTheme.dark);
    await tester.tap(find.text('ورش'));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text(note), findsOneWidget);
  });

  testWidgets('semantics: rows are named buttons, the chosen one selected', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _open(tester);
    final chosen = tester.getSemantics(
      find.bySemanticsLabel('مشاري راشد العفاسي').last,
    );
    expect(chosen.flagsCollection.isSelected, isNotNull);
    expect(find.bySemanticsLabel('ماهر المعيقلي'), findsOneWidget);
    handle.dispose();
  });
}
