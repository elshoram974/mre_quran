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
}
