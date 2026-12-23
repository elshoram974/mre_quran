import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/domain/queue_timeline.dart';

void main() {
  Duration s(int seconds) => Duration(seconds: seconds);
  final timeline = QueueTimeline([s(10), s(5), s(20)], estimated: true);

  test('offsets add up and the total is their sum', () {
    expect(timeline.length, 3);
    expect(timeline.offsetOf(0), Duration.zero);
    expect(timeline.offsetOf(1), s(10));
    expect(timeline.offsetOf(2), s(15));
    expect(timeline.total, s(35));
    expect(timeline.lengthOf(2), s(20));
    expect(timeline.estimated, isTrue);
  });

  test('itemAt finds the item a place falls in', () {
    expect(timeline.itemAt(Duration.zero), 0);
    expect(timeline.itemAt(s(9)), 0);
    expect(timeline.itemAt(s(10)), 1, reason: 'a boundary is the next start');
    expect(timeline.itemAt(s(14)), 1);
    expect(timeline.itemAt(s(15)), 2);
    expect(timeline.itemAt(s(35)), 2, reason: 'the end is in the last item');
    expect(timeline.itemAt(s(900)), 2);
    expect(timeline.itemAt(s(-5)), 0);
  });

  test('positionOf adds the place in the item to its offset', () {
    expect(timeline.positionOf(1, s(3)), s(13));
    expect(timeline.positionOf(2, Duration.zero), s(15));
  });

  test('items of no length are skipped over by itemAt', () {
    final gaps = QueueTimeline([s(4), Duration.zero, s(6)]);
    expect(gaps.itemAt(s(4)), 2);
  });

  test('the empty timeline', () {
    expect(QueueTimeline.empty.isEmpty, isTrue);
    expect(QueueTimeline.empty.total, Duration.zero);
    expect(QueueTimeline.empty.itemAt(s(3)), 0);
    expect(QueueTimeline.empty.estimated, isFalse);
  });

  test('timelines are equal when their lengths and flag are', () {
    expect(QueueTimeline([s(1), s(2)]), QueueTimeline([s(1), s(2)]));
    expect(
      QueueTimeline([s(1)]),
      isNot(QueueTimeline([s(1)], estimated: true)),
    );
    expect(QueueTimeline([s(1)]), isNot(QueueTimeline([s(2)])));
  });

  group('a place in an item whose true length differs from its place', () {
    Duration s(int seconds) => Duration(seconds: seconds);
    final timeline = QueueTimeline(
      <Duration>[s(10), s(20)],
      heads: <Duration>[Duration.zero, s(4)],
    );

    test('is stretched over it, and back', () {
      expect(timeline.onBar(0, s(2), length: s(5)), s(4));
      expect(timeline.timeAt(0, s(4), length: s(5)), s(2));
    });

    test('is itself while the length is not said, and never past it', () {
      expect(timeline.onBar(0, s(2)), s(2));
      expect(timeline.onBar(0, s(12)), s(10));
    });

    test('keeps the basmala and the ayah each on their own part', () {
      // A 2 s basmala laid out as 4 s; then an ayah of 8 s laid out as 16 s.
      expect(timeline.onBar(1, s(1), head: s(2)), s(2));
      expect(timeline.onBar(1, s(2), head: s(2)), s(4));
      expect(timeline.onBar(1, s(6), length: s(10), head: s(2)), s(12));
      expect(timeline.timeAt(1, s(12), length: s(10), head: s(2)), s(6));
      expect(timeline.timeAt(1, s(2), head: s(2)), s(1));
    });
  });

  test('a held length gives way only to better knowledge', () {
    ItemLength of(int seconds, int rank) => (
      head: Duration.zero,
      length: Duration(seconds: seconds),
      estimated: rank == 0,
      rank: rank,
    );
    final held = HeldLengths();
    expect(held.of('a', of(10, 0)), of(10, 0));
    expect(held.of('a', of(12, 0)), of(10, 0));
    expect(held.of('a', of(8, 2)), of(8, 2));
    expect(held.of('a', of(9, 1)), of(8, 2));
    held.clear();
    expect(held.of('a', of(9, 0)), of(9, 0));
  });
}
