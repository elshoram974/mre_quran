import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/theme/quran_colors.dart';
import 'package:mre_quran/features/mushaf/presentation/mushaf_page_furniture.dart';

import '../../helpers/quran_fonts.dart';

const String _surah = 'سورة المرسلات';
const String _name = 'المرسلات';
const String _hizb = 'ثلاثة أرباع الحزب ٥٨';
const String _shortHizb = '¾ الحزب ٥٨';
const String _juz = 'الجزء ٢٩';

/// The wordings of a plan: the surah's, the hizb's (null when left out),
/// and the juz's.
typedef _Plan = (String surah, String? hizb, String juz);

const _Plan _full = (_surah, _hizb, _juz);
const _Plan _short = (_surah, _shortHizb, _juz);
const _Plan _bare = (_name, _shortHizb, _juz);
const _Plan _alone = (_name, null, _juz);

/// Pumps the header of a page, [width] wide, as the page's labels build it.
Future<void> _pump(
  WidgetTester tester, {
  required double width,
  TextDirection direction = TextDirection.rtl,
  double textScale = 1,
  bool marked = true,
  bool hizb = true,
  ThemeData? theme,
  List<String>? taps,
}) async {
  MushafHeaderItem item(
    List<String> wordings, {
    bool marked = false,
    bool primary = false,
  }) => MushafHeaderItem(
    wordings: wordings,
    tooltip: wordings.first,
    onPressed: () => taps?.add(wordings.first),
    marked: marked,
    primary: primary,
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Directionality(
          textDirection: direction,
          child: Scaffold(
            body: Align(
              alignment: AlignmentDirectional.topStart,
              child: SizedBox(
                width: width,
                child: MushafPageHeader(
                  surah: item([_surah, _name], primary: true),
                  hizb: hizb ? item([_hizb, _shortHizb], marked: marked) : null,
                  juz: item([_juz]),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The label written [wording].
Finder _label(String wording) => find.byWidgetPredicate(
  (widget) => widget is MushafPageLabel && widget.label == wording,
);

Finder _words(String wording) =>
    find.descendant(of: _label(wording), matching: find.byType(RichText));

/// Whether [wording] lost its end to an ellipsis.
bool _cut(WidgetTester tester, String wording) =>
    tester.renderObject<RenderParagraph>(_words(wording)).didExceedMaxLines;

/// The wordings shown, as a plan.
_Plan _shown(WidgetTester tester) {
  String? one(List<String> wordings) =>
      wordings.where((w) => _label(w).evaluate().isNotEmpty).singleOrNull;
  return (one([_surah, _name])!, one([_hizb, _shortHizb]), one([_juz])!);
}

/// The width each wording's words take, measured in a wide row.
final Map<String, double> _widths = {};

/// The narrowest row that holds [plan] whole, with its gaps and its labels'
/// padding closed up as far as they go.
Future<double> _snug(WidgetTester tester, _Plan plan) async {
  final (surah, hizb, juz) = plan;
  final words = [surah, ?hizb, juz];
  for (final wording in words) {
    if (_widths.containsKey(wording)) continue;
    // Each wording shows in some row; find one that shows it whole.
    for (var width = 1200.0; width >= 200; width -= 20) {
      await _pump(tester, width: width);
      if (_label(wording).evaluate().isEmpty || _cut(tester, wording)) {
        continue;
      }
      _widths[wording] = tester.getSize(_words(wording)).width.ceilToDouble();
      break;
    }
  }
  return words.fold<double>(
        0,
        (sum, wording) => sum + _widths[wording]! + 2 * AppTokens.spaceTiny,
      ) +
      (words.length - 1) * AppTokens.spaceTiny;
}

void main() {
  setUpAll(loadQuranFonts);
  setUp(_widths.clear);

  for (final direction in TextDirection.values) {
    testWidgets('with room, the surah leads, the juz ends the row and the '
        'hizb sits in the middle, in $direction', (tester) async {
      await _pump(tester, width: 1200, direction: direction);
      expect(_shown(tester), _full);
      final row = tester.getRect(find.byType(MushafPageHeader));
      final surah = tester.getRect(_label(_surah));
      final hizb = tester.getRect(_label(_hizb));
      final juz = tester.getRect(_label(_juz));
      if (direction == TextDirection.rtl) {
        expect(surah.right, closeTo(row.right, 1));
        expect(juz.left, closeTo(row.left, 1));
      } else {
        expect(surah.left, closeTo(row.left, 1));
        expect(juz.right, closeTo(row.right, 1));
      }
      expect(hizb.center.dx, closeTo(row.center.dx, 1));
      for (final wording in [_surah, _hizb, _juz]) {
        expect(_cut(tester, wording), isFalse, reason: wording);
      }
      // A touch target's height, the whole row's.
      expect(surah.height, AppTokens.minTarget);
    });
  }

  testWidgets('a short row writes the hizb shorter, then the surah without '
      '«سورة», then leaves the hizb out: the surah\'s name is never cut', (
    tester,
  ) async {
    for (final (plan, next) in [
      (_full, _short),
      (_short, _bare),
      (_bare, _alone),
    ]) {
      final snug = await _snug(tester, plan);
      await _pump(tester, width: snug);
      expect(_shown(tester), plan, reason: 'at $snug');
      await _pump(tester, width: snug - 1);
      expect(_shown(tester), next, reason: 'at ${snug - 1}');
      final (surah, _, _) = next;
      expect(_cut(tester, surah), isFalse);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('shorter still, the juz is cut before the surah\'s name', (
    tester,
  ) async {
    final snug = await _snug(tester, _alone);
    // Short by less than the juz can give before it is a bare touch target.
    final give = _widths[_juz]! + 2 * AppTokens.spaceTiny - AppTokens.minTarget;
    expect(give, greaterThan(2));
    await _pump(tester, width: snug - 2);
    expect(_shown(tester), _alone);
    expect(_cut(tester, _juz), isTrue);
    expect(_cut(tester, _name), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('at 360 wide, the page\'s room on a phone, and the largest '
      'text, «المرسلات» is whole', (tester) async {
    // The typeset page's width on a 360 phone (the printed page is wider).
    await _pump(tester, width: 360 - 2 * AppTokens.readerGutter, textScale: 2);
    final (surah, _, _) = _shown(tester);
    expect(_cut(tester, surah), isFalse);
    expect(_label(_juz), findsOneWidget);
    expect(_cut(tester, _juz), isFalse);
  });

  for (final direction in TextDirection.values) {
    testWidgets('in the narrowest row, at the largest text, nothing leaves '
        'the row, in $direction', (tester) async {
      for (final width in [320.0, 200.0, 120.0]) {
        await _pump(tester, width: width, direction: direction, textScale: 2);
        final row = tester.getRect(find.byType(MushafPageHeader));
        for (final label in find.byType(MushafPageLabel).evaluate()) {
          final rect = tester.getRect(find.byWidget(label.widget));
          expect(
            rect.left,
            greaterThanOrEqualTo(row.left - 0.01),
            reason: '$width',
          );
          expect(
            rect.right,
            lessThanOrEqualTo(row.right + 0.01),
            reason: '$width',
          );
        }
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('the text scale stops where the words still fit their row', (
    tester,
  ) async {
    await _pump(tester, width: 780);
    final plain = tester.getSize(_words(_juz)).width;
    await _pump(tester, width: 780, textScale: 2);
    expect(
      tester.getSize(_words(_juz)).width,
      closeTo(plain * AppTokens.readerLabelMaxScale, 1),
    );
    for (final wording in [_surah, _hizb, _juz]) {
      expect(
        tester.getSize(_words(wording)).height,
        lessThanOrEqualTo(AppTokens.readerLabelBand),
        reason: wording,
      );
    }
    // The touch targets stay full-size.
    expect(
      tester.getSize(find.byType(MushafPageHeader)).height,
      AppTokens.minTarget,
    );
  });

  testWidgets('a tap on each word does what it says', (tester) async {
    final taps = <String>[];
    await _pump(tester, width: 1200, taps: taps);
    for (final wording in [_surah, _hizb, _juz]) {
      await tester.tap(_label(wording));
    }
    expect(taps, [_surah, _hizb, _juz]);
  });

  testWidgets('the surah\'s name leads in the accent and a size larger; the '
      'hizb and the juz are in a softer ink', (tester) async {
    await _pump(tester, width: 700);
    final colors =
        AppTheme.light.extension<QuranColors>() ??
        QuranColors.from(AppTheme.light.colorScheme);
    TextStyle styleOf(String wording) =>
        ((tester.widget<RichText>(_words(wording)).text as TextSpan)
                    .children!
                    .single
                as TextSpan)
            .style!;
    expect(styleOf(_surah).color, colors.ayahNumber);
    expect(styleOf(_surah).fontSize, AppTokens.readerTitleSize);
    // The app's font, not the Quran's: the page's words stay the page's.
    expect(styleOf(_surah).fontFamily, isNot(AppTokens.quranFontFamily));
    for (final soft in [_hizb, _juz]) {
      expect(styleOf(soft).fontSize, AppTokens.readerLabelSize);
      expect(
        styleOf(soft).color,
        colors.ink.withValues(alpha: AppTokens.readerSecondaryOpacity),
      );
    }
  });

  testWidgets('the words are the page\'s ink and the sign of a quarter\'s '
      'start its accent, in the dark theme', (tester) async {
    await _pump(tester, width: 700, theme: AppTheme.dark);
    final colors =
        AppTheme.dark.extension<QuranColors>() ??
        QuranColors.from(AppTheme.dark.colorScheme);
    // Text.rich wraps the label's words in the default style.
    final outer = tester.widget<RichText>(_words(_hizb)).text as TextSpan;
    final words = outer.children!.single as TextSpan;
    expect(
      words.style?.color,
      colors.ink.withValues(alpha: AppTokens.readerSecondaryOpacity),
    );
    final sign = words.children!.first as TextSpan;
    expect(sign.text, contains(rubElHizb));
    expect(sign.style?.color, colors.ayahNumber);
  });

  testWidgets('the sign of a quarter\'s start shows only where one begins', (
    tester,
  ) async {
    await _pump(tester, width: 700, marked: false);
    expect(
      tester.widget<RichText>(_words(_hizb)).text.toPlainText(),
      isNot(contains(rubElHizb)),
    );
  });

  testWidgets('a page where no quarter begins names only the surah and the '
      'juz', (tester) async {
    await _pump(tester, width: 1200, hizb: false);
    expect(_shown(tester), (_surah, null, _juz));
    expect(find.byType(MushafPageLabel), findsNWidgets(2));
  });
}
