import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/app_icon_badge.dart';
import 'package:mre_quran/core/widgets/app_switch_tile.dart';

void main() {
  for (final direction in TextDirection.values) {
    testWidgets('large text gives the words the whole row, $direction', (
      tester,
    ) async {
      final said = <bool>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Directionality(
              textDirection: direction,
              child: Scaffold(
                body: AppSwitchTile(
                  value: false,
                  onChanged: said.add,
                  icon: Icons.shield_outlined,
                  title: 'Crash reports',
                  subtitle: 'Technical reports, with no personal data.',
                ),
              ),
            ),
          ),
        ),
      );
      final title = tester.getRect(find.text('Crash reports'));
      expect(
        title.top,
        greaterThanOrEqualTo(tester.getRect(find.byType(AppIconBadge)).bottom),
      );
      expect(title.top, greaterThan(tester.getRect(find.byType(Switch)).top));
      await tester.tap(find.text('Crash reports'));
      expect(said, [true]);
    });
  }

  testWidgets('a number in a badge is shrunk, never cut', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Center(child: AppIconBadge.text('114')),
        ),
      ),
    );
    expect(
      tester.getRect(find.text('114')).width,
      lessThanOrEqualTo(tester.getRect(find.byType(AppIconBadge)).width),
    );
    expect(tester.takeException(), isNull);
  });
}
