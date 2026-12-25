import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/app_card.dart';
import 'package:mre_quran/core/widgets/app_group_card.dart';

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('the first and last rows reach the edges, so their ripple '
        'fills the card to its corners ($platform)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light.copyWith(platform: platform),
          home: Scaffold(
            body: ListView(
              children: [
                AppGroupCard(
                  children: [
                    ListTile(title: const Text('a'), onTap: () {}),
                    ListTile(title: const Text('b'), onTap: () {}),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      final card = tester.getRect(find.byType(AppCard));
      final first = tester.getRect(find.byType(ListTile).first);
      final last = tester.getRect(find.byType(ListTile).last);
      // Within the card's hairline edge.
      expect(first.top - card.top, lessThanOrEqualTo(1));
      expect(card.bottom - last.bottom, lessThanOrEqualTo(1));
      expect(first.width, greaterThanOrEqualTo(card.width - 2));
    });
  }
}
