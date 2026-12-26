import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/qiraa.dart';
import 'package:mre_quran/features/recitation/domain/recitation_prefs.dart';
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
  Size size = const Size(390, 844),
  RecitationPrefs prefs = const RecitationPrefs(),
}) async {
  final h = await pumpRecitationBar(
    tester,
    locale: locale,
    edition: edition,
    textScale: textScale,
    theme: theme,
    size: size,
    prefs: prefs,
  );
  await tester.tap(
    find.byTooltip(
      locale.languageCode == 'ar' ? 'تغيير القارئ' : 'Change reciter',
    ),
  );
  await _settle(tester);
  return h;
}

Future<void> _search(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await _settle(tester);
}

Finder _sheikh(String id) => find.byKey(ValueKey('sheikh-$id'));

void main() {
  const note = 'القراءة هنا للصوت فقط، المصحف كما هو';

  testWidgets('opens with the readings, the sheikhs and one tick', (
    tester,
  ) async {
    await _open(tester);
    expect(find.byType(ReciterPickerSheet), findsOneWidget);
    expect(find.text('حفص'), findsOneWidget);
    expect(find.text('ورش'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    // The most listened to come first, in the order of the catalogue.
    expect(_sheikh('muaiqly'), findsOneWidget);
    expect(_sheikh('alafasy'), findsOneWidget);
    expect(
      tester.getTopLeft(_sheikh('muaiqly')).dy,
      lessThan(tester.getTopLeft(_sheikh('alafasy')).dy),
    );
    // The sheikh in use is ticked, and only he.
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    // The Mushaf and the listening reading agree: nothing to explain.
    expect(find.text(note), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a sheikh with several recordings says which, and none is '
      'lost', (tester) async {
    await _open(tester);
    await _search(tester, 'الحصري');
    // Found in other readings too, so each says which it is of.
    expect(
      find.textContaining('مرتّل · مجوَّد · المعلّم مع وقفة للترديد · '),
      findsOneWidget,
    );
    await tester.tap(_sheikh('husary'));
    await _settle(tester);
    for (final reciter in RecitersCatalogue.recitationsOf('husary')) {
      expect(
        find.byKey(ValueKey('style-${reciter.id}')),
        findsOneWidget,
        reason: reciter.id,
      );
    }
    // Every sheikh with a style has all of them to choose.
    for (final sheikh in RecitersCatalogue.sheikhs) {
      expect(
        RecitersCatalogue.recitationsOf(sheikh.id),
        isNotEmpty,
        reason: sheikh.id,
      );
    }
  });

  testWidgets('the search looks through every reading, and a sheikh of '
      'another is heard in his', (tester) async {
    final h = await _open(tester);
    expect(_sheikh('douri-saltani'), findsNothing);
    await _search(tester, 'السلطني');
    expect(_sheikh('douri-saltani'), findsOneWidget);
    await tester.tap(_sheikh('douri-saltani'));
    await _settle(tester);
    expect(find.byType(ReciterPickerSheet), findsNothing);
    expect(h.container.read(listeningQiraaProvider).id, 'douri');
    expect(h.container.read(currentReciterProvider).sheikhId, 'douri-saltani');
  });

  testWidgets('a style chosen is remembered and the sheet closes', (
    tester,
  ) async {
    final h = await _open(tester);
    await _search(tester, 'الحصري');
    await tester.tap(_sheikh('husary'));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('style-husary-mujawwad')));
    await _settle(tester);
    expect(find.byType(ReciterPickerSheet), findsNothing);
    expect(h.prefs.prefs.lastReciterByQiraa['hafs'], 'husary-mujawwad');
  });

  testWidgets('the sheikh in use is open on his recording', (tester) async {
    await _open(
      tester,
      prefs: const RecitationPrefs(
        lastReciterByQiraa: {'hafs': 'minshawi-teacher'},
      ),
    );
    expect(
      find.byKey(const ValueKey('style-minshawi-teacher')),
      findsOneWidget,
    );
    final chip = tester.widget<ChoiceChip>(
      find.byKey(const ValueKey('style-minshawi-teacher')),
    );
    expect(chip.selected, isTrue);
  });

  testWidgets('search finds a sheikh by either spelling and in English', (
    tester,
  ) async {
    await _open(tester);
    await _search(tester, 'مشارى');
    expect(_sheikh('alafasy'), findsOneWidget);
    expect(_sheikh('muaiqly'), findsNothing);
    await _search(tester, 'Sudais');
    expect(_sheikh('sudais'), findsOneWidget);
    expect(_sheikh('alafasy'), findsNothing);
    await _search(tester, 'ؤؤؤؤؤ');
    expect(find.text('لا يوجد قارئ بهذا الاسم.'), findsOneWidget);
  });

  testWidgets('a starred sheikh goes first, once, under «المفضلة»', (
    tester,
  ) async {
    final h = await _open(tester);
    expect(find.text('المفضلة'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('star-sudais')));
    await _settle(tester);
    expect(h.prefs.prefs.favouriteSheikhs, ['sudais']);
    expect(find.text('المفضلة'), findsOneWidget);
    expect(find.text('كل القرّاء، الأكثر سماعًا أولًا'), findsOneWidget);
    expect(_sheikh('sudais'), findsOneWidget);
    expect(
      tester.getTopLeft(_sheikh('sudais')).dy,
      lessThan(tester.getTopLeft(_sheikh('muaiqly')).dy),
    );
    // Taking the star away puts him back in his place.
    await tester.tap(find.byKey(const ValueKey('star-sudais')));
    await _settle(tester);
    expect(h.prefs.prefs.favouriteSheikhs, isEmpty);
    expect(find.text('المفضلة'), findsNothing);
    expect(
      tester.getTopLeft(_sheikh('muaiqly')).dy,
      lessThan(tester.getTopLeft(_sheikh('sudais')).dy),
    );
  });

  testWidgets('the stars saved before come back first', (tester) async {
    await _open(
      tester,
      prefs: const RecitationPrefs(favouriteSheikhs: ['shuraym']),
    );
    expect(find.text('المفضلة'), findsOneWidget);
    expect(
      tester.getTopLeft(_sheikh('shuraym')).dy,
      lessThan(tester.getTopLeft(_sheikh('muaiqly')).dy),
    );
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
    // The sheikhs of Warsh now.
    for (final sheikh in RecitersCatalogue.sheikhsOf('warsh')) {
      expect(_sheikh(sheikh.id), findsOneWidget, reason: sheikh.id);
    }
    expect(_sheikh('alafasy'), findsNothing);
    // Back to the Mushaf's reading: follows it again, the note goes.
    await tester.tap(find.text('حفص'));
    await _settle(tester);
    expect(h.prefs.prefs.qiraaOverride, isNull);
    expect(find.text(note), findsNothing);
    expect(h.container.read(printedEditionProvider), MushafEditions.hafs);
  });

  testWidgets('every reading is offered, with the sheikhs of its own', (
    tester,
  ) async {
    final h = await _open(tester);
    for (final name in ['حفص', 'شعبة', 'ورش', 'قالون', 'الدوري']) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    await tester.tap(find.text('قالون'));
    await _settle(tester);
    expect(h.container.read(listeningQiraaProvider), Qiraa.qalon);
    expect(_sheikh('qalon-hudhaify'), findsOneWidget);
    expect(_sheikh('qalon-husary'), findsOneWidget);
    expect(_sheikh('alafasy'), findsNothing);
    // A voice of Qalun is heard with the Hafs Mushaf in front, and says so.
    expect(find.text(note), findsOneWidget);
    await tester.tap(_sheikh('qalon-husary'));
    await _settle(tester);
    expect(h.prefs.prefs.lastReciterByQiraa['qalon'], 'qalon-husary');
    expect(h.container.read(printedEditionProvider), MushafEditions.hafs);
  });

  testWidgets('the Mushaf of Qalun opens on the sheikhs of Qalun', (
    tester,
  ) async {
    final h = await _open(tester, edition: MushafEditions.qalon);
    expect(_sheikh('qalon-hudhaify'), findsOneWidget);
    expect(find.text(note), findsNothing);
    expect(h.container.read(listeningQiraaProvider), Qiraa.qalon);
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

  testWidgets('choosing a sheikh with one recording remembers it and '
      'closes the sheet', (tester) async {
    final h = await _open(tester);
    await tester.tap(_sheikh('muaiqly'));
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
    await tester.tap(_sheikh('muaiqly'));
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
    final h = await _open(tester, locale: const Locale('en'));
    expect(find.text('Hafs'), findsOneWidget);
    expect(find.text('Warsh'), findsOneWidget);
    expect(find.text('Reciter'), findsOneWidget);
    expect(_sheikh('muaiqly'), findsOneWidget);
    await _search(tester, 'Husary');
    expect(find.textContaining('Murattal'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('star-husary')));
    await _settle(tester);
    expect(h.prefs.prefs.favouriteSheikhs, ['husary']);
    expect(find.text('Favourites'), findsOneWidget);
    await _search(tester, 'zzzzz');
    expect(find.text('No reciter has this name.'), findsOneWidget);
    await _search(tester, '');
    expect(find.text('All reciters, most listened to first'), findsOneWidget);
    await tester.tap(find.text('Warsh'));
    await _settle(tester);
    expect(
      find.text(
        'The reading here is for the sound only, the Mushaf stays as it is',
      ),
      findsOneWidget,
    );
  });

  for (final (name, size) in [
    ('compact', const Size(360, 640)),
    ('medium', const Size(700, 900)),
    ('expanded', const Size(1100, 800)),
  ]) {
    testWidgets('$name width: lists, searches and opens a style', (
      tester,
    ) async {
      await _open(tester, size: size);
      expect(_sheikh('muaiqly'), findsOneWidget);
      await _search(tester, 'المنشاوي');
      await tester.tap(_sheikh('minshawi'));
      await _settle(tester);
      expect(
        find.byKey(const ValueKey('style-minshawi-teacher')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('dark theme and large text (2.0) do not overflow', (
    tester,
  ) async {
    await _open(tester, textScale: 2, theme: AppTheme.dark);
    await _search(tester, 'الحصري');
    await tester.tap(_sheikh('husary'));
    await _settle(tester);
    await tester.tap(find.text('ورش'));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text(note), findsOneWidget);
  });

  testWidgets('semantics: rows are named buttons, stars say whom, the one '
      'in use is selected', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester);
    final chosen = tester.getSemantics(
      find.bySemanticsLabel('مشاري راشد العفاسي').last,
    );
    expect(chosen.flagsCollection.isSelected, isNotNull);
    expect(find.bySemanticsLabel('ماهر المعيقلي'), findsOneWidget);
    expect(find.byTooltip('أضف ماهر المعيقلي إلى المفضلة'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('star-muaiqly')));
    await _settle(tester);
    expect(find.byTooltip('أزل ماهر المعيقلي من المفضلة'), findsOneWidget);
    handle.dispose();
  });
}
