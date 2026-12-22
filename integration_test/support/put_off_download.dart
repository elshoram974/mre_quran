import 'package:flutter_test/flutter_test.dart';

/// The printed Mushaf's download is offered over the reader at no fixed
/// moment, and covers what a test is about to tap: it is put off wherever it
/// is met. [settle] lets the sheet close.
Future<void> putOffDownload(
  WidgetTester tester,
  Future<void> Function() settle,
) async {
  final later = find.text('المتابعة دون تنزيل');
  if (later.evaluate().isNotEmpty) {
    await tester.tap(later);
    await settle();
  }
}
