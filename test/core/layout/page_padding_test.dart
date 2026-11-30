import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/layout/adaptive_layout.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';

/// [pagePadding] for a window [width] wide with [padding], read in
/// [direction].
Future<EdgeInsetsDirectional> _padding(
  WidgetTester tester, {
  required TextDirection direction,
  double width = 852,
  EdgeInsets padding = EdgeInsets.zero,
}) async {
  late EdgeInsetsDirectional result;
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(size: Size(width, 393), padding: padding),
      child: Directionality(
        textDirection: direction,
        child: Builder(
          builder: (context) {
            result = pagePadding(context);
            return const SizedBox();
          },
        ),
      ),
    ),
  );
  return result;
}

void main() {
  // A phone on its side with its notch on the left.
  const notchLeft = EdgeInsets.only(left: 59, top: 0, bottom: 21);

  testWidgets('in Arabic, a notch on the left is at the end', (tester) async {
    final padding = await _padding(
      tester,
      direction: TextDirection.rtl,
      padding: notchLeft,
    );
    expect(padding.start, AppTokens.gutterWide);
    expect(padding.end, AppTokens.gutterWide + 59);
    expect(padding.top, AppTokens.pageEdge);
    expect(padding.bottom, 21 + AppTokens.pageEdge);
  });

  testWidgets('in English, a notch on the left is at the start', (
    tester,
  ) async {
    final padding = await _padding(
      tester,
      direction: TextDirection.ltr,
      padding: notchLeft,
    );
    expect(padding.start, AppTokens.gutterWide + 59);
    expect(padding.end, AppTokens.gutterWide);
  });

  testWidgets('a compact window keeps its narrow gutter', (tester) async {
    final padding = await _padding(
      tester,
      direction: TextDirection.rtl,
      width: 390,
    );
    expect(padding.start, AppTokens.gutterCompact);
    expect(padding.end, AppTokens.gutterCompact);
  });
}
