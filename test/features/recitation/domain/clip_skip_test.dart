import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/domain/clip_skip.dart';

void main() {
  const skip = ClipSkip(Duration(seconds: 10), Duration(seconds: 15));
  const other = ClipSkip(Duration(seconds: 20), Duration(seconds: 22));

  test('a stretch covers its start up to, not including, its end', () {
    expect(skip.covers(const Duration(milliseconds: 9999)), isFalse);
    expect(skip.covers(const Duration(seconds: 10)), isTrue);
    expect(skip.covers(const Duration(milliseconds: 14999)), isTrue);
    expect(skip.covers(const Duration(seconds: 15)), isFalse);
  });

  test('inside a stretch, play goes on from its end', () {
    expect(skipTarget([skip], const Duration(seconds: 12)), skip.to);
    expect(skipTarget([skip], const Duration(seconds: 10)), skip.to);
  });

  test('outside every stretch nothing is skipped', () {
    expect(skipTarget([skip, other], const Duration(seconds: 3)), isNull);
    expect(skipTarget([skip, other], const Duration(seconds: 15)), isNull);
    expect(skipTarget([skip, other], const Duration(seconds: 22)), isNull);
    expect(skipTarget(const <ClipSkip>[], const Duration(seconds: 12)), isNull);
  });

  test('the right stretch of several is used', () {
    expect(skipTarget([skip, other], const Duration(seconds: 21)), other.to);
  });

  test('stretches are equal by their ends', () {
    expect(skip, const ClipSkip(Duration(seconds: 10), Duration(seconds: 15)));
    expect(
      skip.hashCode,
      const ClipSkip(Duration(seconds: 10), Duration(seconds: 15)).hashCode,
    );
    expect(skip, isNot(other));
  });
}
