import '../../quran_index/domain/quran_metadata.dart';
import 'recitation_item.dart';

/// One playlist entry's part of a queue: the items from [first] to [last], and
/// the ayahs they say.
typedef QueueEntry = ({
  String id,
  int first,
  int last,
  AyahRef from,
  AyahRef to,
});

/// The entries of the playlist [queue] plays, in the order they are heard;
/// empty for any other queue.
List<QueueEntry> queueEntries(RecitationQueue queue) {
  final out = <QueueEntry>[];
  final items = queue.items;
  for (var i = 0; i < items.length;) {
    final id = items[i].entryId;
    var last = i;
    while (last + 1 < items.length && items[last + 1].entryId == id) {
      last++;
    }
    if (id != null) {
      out.add((
        id: id,
        first: i,
        last: last,
        from: items[i].ayahRef,
        to: items[last].ayahRef,
      ));
    }
    i = last + 1;
  }
  return out;
}
