import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/app_action_strip.dart';
import 'package:mre_quran/core/widgets/app_group_card.dart';
import 'package:mre_quran/core/widgets/app_surface_card.dart';
import 'package:mre_quran/features/mushaf/presentation/ayah_actions_sheet.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_texts.dart';
import 'package:mre_quran/features/quran_text/domain/quran_text.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/presentation/recitation_picker_sheet.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/fake_quran_metadata_source.dart';
import '../../helpers/fake_quran_text_source.dart';

void main() {
  Future<void> open(
    WidgetTester tester, {
    Locale locale = const Locale('ar'),
    ThemeData? theme,
    Size size = const Size(390, 844),
    double textScale = 1,
    VoidCallback? onSelectMore,
    List<Override> overrides = const [],
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final container = ProviderContainer(
      overrides: [
        quranMetadataSourceProvider.overrideWithValue(
          FakeQuranMetadataSource(),
        ),
        quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
        ...overrides,
      ],
    );
    addTearDown(container.dispose);
    final text = await tester.runAsync(
      () => container.read(quranTextProvider.future),
    ) as QuranText;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showAyahActions(
                  context,
                  HafsAyahTexts(text, fontFamily: 'KfgqpcHafs'),
                  // Ayat al-Kursi: far longer than one line.
                  const AyahRef(2, 255),
                  onSelectMore: onSelectMore,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  for (final (status, ayah, label) in [
    (RecitationStatus.playing, const AyahRef(2, 255), 'إيقاف مؤقت'),
    (RecitationStatus.paused, const AyahRef(2, 255), 'تابع'),
    (RecitationStatus.playing, const AyahRef(2, 1), 'استمع من هنا'),
  ]) {
    testWidgets('with $status at $ayah the button says $label', (tester) async {
      await open(
        tester,
        overrides: [
          currentAyahProvider.overrideWithValue(ayah),
          recitationControllerProvider.overrideWith(() => _Heard(status)),
        ],
      );
      expect(find.text(label), findsOneWidget);
    });
  }

  testWidgets('the pressed ayah floats above the sheet, on one line', (
    tester,
  ) async {
    await open(tester);
    final preview = find.byType(AyahPreview);
    expect(preview, findsOneWidget);
    final verse = tester.widget<RichText>(
      find.descendant(of: preview, matching: find.byType(RichText)).first,
    );
    expect(verse.maxLines, 1);
    expect(verse.softWrap, isFalse);
    // A long ayah glides on one line that can be scrolled by hand.
    expect(
      find.descendant(
        of: preview,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is SingleChildScrollView &&
              widget.scrollDirection == Axis.horizontal,
        ),
      ),
      findsOneWidget,
    );
    final card = tester.getRect(
      find.descendant(of: preview, matching: find.byType(AppSurfaceCard)),
    );
    final line = tester.getRect(
      find.descendant(of: preview, matching: find.byType(RichText)).first,
    );
    // It shows its beginning first: the first word near the right edge.
    expect(card.right - line.right, lessThan(32));
    final direction = tester.widget<Directionality>(
      find.descendant(of: preview, matching: find.byType(Directionality)).first,
    );
    expect(direction.textDirection, TextDirection.rtl);
    // Above the sheet, outside it.
    expect(
      tester.getRect(preview).bottom,
      lessThan(tester.getRect(find.byType(AppActionStrip)).top),
    );
    expect(find.textContaining('البقرة'), findsWidgets);
  });

  testWidgets('copy, share and bookmark come first, then the longer rows', (
    tester,
  ) async {
    await open(tester, onSelectMore: () {});
    final strip = find.byType(AppActionStrip);
    for (final label in ['نسخ الآية', 'مشاركة', 'إضافة علامة']) {
      expect(
        find.descendant(of: strip, matching: find.text(label)),
        findsOneWidget,
      );
    }
    final group = find.byType(AppGroupCard);
    for (final label in ['التفسير', 'سبب النزول', 'تحديد أكثر من آية']) {
      expect(
        find.descendant(of: group, matching: find.text(label)),
        findsOneWidget,
      );
    }
    expect(
      tester.getRect(strip).bottom,
      lessThanOrEqualTo(tester.getRect(group).top),
    );
    // Copy is read before share: to its right in Arabic, or on a row above
    // it when the words are too wide for one row, as in the test's font.
    final copy = tester.getCenter(find.text('نسخ الآية'));
    final share = tester.getCenter(find.text('مشاركة'));
    expect(
      copy.dy < share.dy - 1 ||
          ((copy.dy - share.dy).abs() <= 1 && copy.dx > share.dx),
      isTrue,
      reason: 'copy at $copy, share at $share',
    );
  });

  testWidgets('the remembered reciter is named, and can be changed there', (
    tester,
  ) async {
    await open(tester);
    final row = find.byKey(const ValueKey('ayahReciter'));
    expect(
      find.descendant(of: row, matching: find.text('مشاري راشد العفاسي')),
      findsOneWidget,
    );
    // Listening stays one tap, above the row.
    expect(
      tester.getRect(find.text('استمع')).bottom,
      lessThan(tester.getRect(row).top),
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(ReciterPickerSheet), findsOneWidget);
  });

  testWidgets('choosing more ayahs closes the sheet and starts the choice', (
    tester,
  ) async {
    var started = 0;
    await open(tester, onSelectMore: () => started++);
    await tester.tap(find.text('تحديد أكثر من آية'));
    await tester.pumpAndSettle();
    expect(started, 1);
    expect(find.byType(AyahPreview), findsNothing);
  });

  for (final (name, locale, theme, size, scale) in [
    ('English', const Locale('en'), null, const Size(390, 844), 1.0),
    ('dark', const Locale('ar'), AppTheme.dark, const Size(390, 844), 1.0),
    ('large text', const Locale('ar'), null, const Size(390, 844), 2.0),
    ('compact', const Locale('ar'), null, const Size(320, 568), 1.0),
    (
      'a phone on its side',
      const Locale('ar'),
      null,
      const Size(844, 390),
      1.0,
    ),
    ('expanded', const Locale('ar'), null, const Size(1280, 800), 1.0),
  ]) {
    testWidgets('lays out without overflow: $name', (tester) async {
      await open(
        tester,
        locale: locale,
        theme: theme,
        size: size,
        textScale: scale,
        onSelectMore: () {},
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(AyahPreview), findsOneWidget);
    });
  }
}

/// A player standing at [status].
class _Heard extends RecitationController {
  _Heard(this.status);

  final RecitationStatus status;

  @override
  RecitationState build() => RecitationState(status: status);
}
