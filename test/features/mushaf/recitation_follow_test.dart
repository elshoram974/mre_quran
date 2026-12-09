import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/application/recitation_follow.dart';

void main() {
  int? follow({
    int shown = 5,
    int target = 9,
    bool spread = false,
    bool detached = false,
    bool choosing = false,
  }) => recitationFollowPage(
    shown: shown,
    target: target,
    spread: spread,
    detached: detached,
    choosing: choosing,
  );

  test('turns to the page of the ayah recited', () {
    expect(follow(), 9);
  });

  test('stays when the ayah is already in view', () {
    expect(follow(target: 5), isNull);
  });

  test('in a spread, the facing page counts as in view', () {
    expect(follow(shown: 5, target: 6, spread: true), isNull);
    expect(follow(shown: 6, target: 5, spread: true), isNull);
    expect(follow(shown: 5, target: 7, spread: true), 7);
  });

  test('stays once the person turned by hand, until they follow again', () {
    expect(follow(detached: true), isNull);
  });

  test('stays while ayahs are being chosen', () {
    expect(follow(choosing: true), isNull);
  });
}
