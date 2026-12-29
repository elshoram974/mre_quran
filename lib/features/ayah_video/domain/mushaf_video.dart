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
