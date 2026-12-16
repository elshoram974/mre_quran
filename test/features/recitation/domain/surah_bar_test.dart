import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/domain/surah_bar.dart';

void main() {
  Duration s(int seconds) => Duration(seconds: seconds);

  test('an estimate moving a little does not move the bar', () {
    final steady = SteadyLength();
    expect(steady.of('a', s(100), estimated: true), s(100));
    expect(steady.of('a', s(103), estimated: true), s(100));
    expect(steady.of('a', s(96), estimated: true), s(100));
  });

  test('a real change, another surah or an exact length moves it', () {
    final steady = SteadyLength();
    expect(steady.of('a', s(100), estimated: true), s(100));
    expect(steady.of('a', s(120), estimated: true), s(120));
    expect(steady.of('b', s(121), estimated: true), s(121));
    expect(steady.of('b', s(122), estimated: false), s(122));
  });

  test('a place keeps its share of a bar of another length', () {
    expect(SteadyLength.rescale(s(50), from: s(100), to: s(200)), s(100));
    expect(SteadyLength.rescale(s(50), from: s(100), to: s(100)), s(50));
    expect(SteadyLength.rescale(s(50), from: Duration.zero, to: s(10)), s(50));
  });
}
