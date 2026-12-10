import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/time/clock_text.dart';

void main() {
  test('minutes, then hours, then days', () {
    expect(clockText(const Duration(seconds: 125)), '2:05');
    expect(clockText(const Duration(minutes: 62, seconds: 5)), '1:02:05');
    expect(clockText(const Duration(days: 1, minutes: 2)), '1:00:02:00');
    expect(clockText(const Duration(seconds: -3)), '0:00');
  });

  test('an elapsed time takes the shape of the total beside it', () {
    expect(
      clockText(const Duration(seconds: 125), widest: const Duration(hours: 2)),
      '0:02:05',
    );
  });
}
