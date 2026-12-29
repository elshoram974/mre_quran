import '../../quran_index/domain/quran_metadata.dart';
import 'video_timeline.dart';

/// When an ayah is heard in a video.
typedef AyahSpan = ({AyahRef ref, int startMs, int endMs});

/// When each ayah of [timeline] is heard, [refs] being its ayahs in order:
/// each until the next begins, the first from the start and the last to the
/// end. Ayahs the timeline does not reach yet are left out.
List<AyahSpan> ayahSpans(VideoTimeline timeline, List<AyahRef> refs) {
  final starts = [for (final word in timeline.ayahStarts) timeline.starts[word]]
    ..sort();
  return [
    for (var i = 0; i < starts.length && i < refs.length; i++)
      (
        ref: refs[i],
        startMs: i == 0 ? 0 : starts[i],
        endMs: i + 1 < starts.length ? starts[i + 1] : timeline.totalMs,
      ),
  ];
}

/// A page one ayah is printed on, and how much of the ayah stands there.
typedef AyahPlace = ({int page, double share});

/// [spans] on their pages, [places] giving each ayah's: one printed over two
/// pages is lit on the first for its share of the time, then on the next.
List<({AyahSpan span, int page})> pageSpans(
  List<AyahSpan> spans,
  Map<AyahRef, List<AyahPlace>> places,
) {
  final shown = <({AyahSpan span, int page})>[];
  for (final span in spans) {
    final on = places[span.ref]!;
    final whole = on.fold(0.0, (sum, place) => sum + place.share);
    var passed = 0.0;
    var from = span.startMs;
    for (final (i, place) in on.indexed) {
      passed += place.share;
      final to = i + 1 == on.length || whole <= 0
          ? span.endMs
          : span.startMs +
                ((span.endMs - span.startMs) * passed / whole).round();
      shown.add((
        span: (ref: span.ref, startMs: from, endMs: to),
        page: place.page,
      ));
      from = to;
    }
  }
  return shown;
}
