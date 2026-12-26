import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/widgets/app_label_value_row.dart';

void main() {
  for (final direction in TextDirection.values) {
    testWidgets('a short value ends where the row ends ($direction)', (
      tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: direction,
          child: const Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 300,
              child: AppLabelValueRow(label: Text('label'), value: Text('4')),
            ),
          ),
        ),
      );
      final row = tester.getRect(find.byType(AppLabelValueRow));
      final value = tester.getRect(find.text('4'));
      final label = tester.getRect(find.text('label'));
      if (direction == TextDirection.rtl) {
        expect(value.left, row.left);
        expect(label.right, row.right);
      } else {
        expect(value.right, row.right);
        expect(label.left, row.left);
      }
    });
  }
}
