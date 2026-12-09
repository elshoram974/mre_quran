import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_reading_blocks.dart';
import 'package:mre_quran/features/adhkar/domain/dhikr.dart';
import 'package:mre_quran/features/adhkar/presentation/evidence_sheet.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/memory_settings_repository.dart';

const _hadith =
    'حَدَّثَنَا آدَمُ، عَنْ أَنَسٍ، قَالَ كَانَ النَّبِيُّ إِذَا دَخَلَ '
    'الْخَلاَءَ قَالَ " اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْخُبُثِ '
    'وَالْخَبَائِثِ ".';

/// A dhikr with every part of its evidence: a source that only says where it
/// is found, a virtue, the hadith, and two lines of word meanings.
const _dhikr = Dhikr(
  order: 401,
  text: 'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْخُبُثِ وَالْخَبَائِثِ',
  repeat: 1,
  repeatLabel: 'مرة',
  source: 'أخرجه البخاري (142، 6322)، ومسلم (375).',
  variant: 0,
  virtue: 'من قالها حين يدخل الخلاء حُفظ من الشياطين.',
  hadithText: _hadith,
  vocabulary: '(الخبث) أي: ذكور الشياطين.\n(الخبائث) أي: إناثهم.',
);

Future<void> _open(
  WidgetTester tester, {
  Dhikr dhikr = _dhikr,
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  double width = 390,
  double textScale = 1,
}) async {
  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
      ],
      child: MaterialApp(
        theme: theme ?? AppTheme.light,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => EvidenceSheet.show(context, dhikr),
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

/// The base style of the selectable text that reads [words].
TextStyle _styleOf(WidgetTester tester, String words) => tester
    .widget<SelectableText>(
      find.byWidgetPredicate(
        (widget) =>
            widget is SelectableText &&
            (widget.textSpan?.toPlainText().contains(words) ?? false),
      ),
    )
    .style!;

void main() {
  testWidgets('the hadith is quoted, with where it is found muted under it', (
    tester,
  ) async {
    await _open(tester);
    final quote = find.byType(AppReadingQuote);
    expect(quote, findsOneWidget);
    for (final words in ['أَعُوذُ بِكَ مِنَ الْخُبُثِ', 'أخرجه البخاري']) {
      expect(
        find.descendant(
          of: quote,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is SelectableText &&
                (widget.textSpan?.toPlainText().contains(words) ?? false),
          ),
        ),
        findsOneWidget,
      );
    }
    // The source is not a section of its own when it only cites.
    expect(find.text('المصدر'), findsNothing);
    final scheme = AppTheme.light.colorScheme;
    final hadith = _styleOf(tester, 'حَدَّثَنَا آدَمُ');
    final source = _styleOf(tester, 'أخرجه البخاري');
    expect(hadith.fontSize, AppTokens.evidenceFontSize);
    expect(source.color, scheme.onSurfaceVariant);
    expect(
      source.fontSize,
      closeTo(AppTokens.evidenceFontSize * AppTokens.readingAsideScale, 0.01),
    );
    // Each word meaning on a line of its own.
    expect(_styleOf(tester, '(الخبث)'), isNotNull);
    expect(_styleOf(tester, '(الخبائث)'), isNotNull);
    expect(find.text('نص الحديث'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a dua with no evidence opens a sheet with no empty section', (
    tester,
  ) async {
    await _open(
      tester,
      dhikr: const Dhikr(
        order: 1,
        text: 'رَبِّ اغْفِرْ لِي',
        repeat: 1,
        repeatLabel: 'مرة',
        variant: 0,
      ),
    );
    expect(find.text('الدليل'), findsOneWidget);
    expect(find.text('المصدر'), findsNothing);
    expect(find.byType(AppReadingQuote), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a source that quotes words is a section of its own', (
    tester,
  ) async {
    await _open(
      tester,
      dhikr: const Dhikr(
        order: 1,
        text: 'سبحان الله',
        repeat: 1,
        repeatLabel: 'مرة',
        source: 'عن أنس يرفعه: ((لأن أقعد مع قوم يذكرون الله)).',
        variant: 0,
        hadithText: 'حدثنا قتيبة عن أنس.',
      ),
    );
    expect(find.text('المصدر'), findsOneWidget);
    expect(
      _styleOf(tester, 'عن أنس يرفعه').color,
      AppTheme.light.colorScheme.onSurface,
    );
  });

  for (final (name, locale, theme, width, scale) in [
    ('English, dark, medium', const Locale('en'), AppTheme.dark, 700.0, 1.0),
    (
      'Arabic, text at 2, compact',
      const Locale('ar'),
      AppTheme.light,
      390.0,
      2.0,
    ),
    (
      'English, dark, text at 2, expanded',
      const Locale('en'),
      AppTheme.dark,
      1000.0,
      2.0,
    ),
  ]) {
    testWidgets('lays out without error: $name', (tester) async {
      await _open(
        tester,
        locale: locale,
        theme: theme,
        width: width,
        textScale: scale,
      );
      expect(find.byType(AppReadingQuote), findsOneWidget);
      // The evidence is Arabic whatever the interface language is.
      expect(
        Directionality.of(tester.element(find.byType(AppReadingQuote))),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
