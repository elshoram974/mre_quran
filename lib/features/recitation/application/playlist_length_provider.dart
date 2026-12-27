import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../data/duration_table.dart';
import '../data/reciters_catalogue.dart';
import '../domain/playlist.dart';
import '../domain/recitation_item.dart';
import 'clip_lengths.dart';
import 'playlists_providers.dart';
import 'recitation_controller.dart';
import 'recitation_providers.dart';
import 'span_items.dart';

/// How long a playlist is, and each of its entries by its id. It is
/// [estimated] when some recording's length is not known beforehand.
typedef PlaylistLength = ({
  Duration total,
  Map<String, Duration> entries,
  bool estimated,
});

/// How long the playlist with this id is, heard once over in the voices it
/// would be played in now; null when it is empty or gone, or nothing is known
/// of its recordings. From what ships with the app alone: nothing is fetched
/// (D-267).
final playlistLengthProvider = FutureProvider.autoDispose
    .family<PlaylistLength?, String>((ref, id) async {
      final playlist = ref.watch(playlistProvider(id));
      final current = ref.watch(currentReciterProvider);
      if (playlist == null || playlist.entries.isEmpty) return null;
      final metadata = await ref.watch(quranMetadataProvider.future);
      final lengths = ClipLengths();
      final tables = <String, DurationTable?>{};

      Future<Duration?> known(PlaylistEntry entry) async {
        final reciter =
            (entry.reciterId == null
                ? null
                : RecitersCatalogue.byId(entry.reciterId!)) ??
            current;
        if (!tables.containsKey(reciter.id)) {
          final table = await ref.watch(durationTableProvider(reciter).future);
          tables[reciter.id] = table;
          if (table != null) lengths.addTable(reciter.id, table);
        }
        final items = spanItems(metadata, reciter, entry.from, entry.to);
        if (!reciter.isSurahRecording) return _sum(items, lengths);
        final table = tables[reciter.id];
        var sum = Duration.zero;
        for (var i = 0; i < items.length;) {
          final surah = items[i].surah;
          var last = i;
          while (last + 1 < items.length && items[last + 1].surah == surah) {
            last++;
          }
          final clipOf = ref.read(surahClipOfProvider);
          final start = items[i].ayah == 1
              ? Duration.zero
              : (await clipOf(items[i]))?.start;
          // The last ayah ends with the recording.
          final end = items[last].ayah == metadata.surahs[surah - 1].ayahCount
              ? table?.surah(surah)
              : (await clipOf(items[last]))?.end;
          if (start == null || end == null || end <= start) {
            return _sum(items, lengths);
          }
          sum += end - start;
          i = last + 1;
        }
        return sum;
      }

      final entries = <String, Duration>{};
      var estimated = false;
      var total = Duration.zero;
      for (final entry in playlist.entries) {
        var length = await known(entry);
        if (length == null) {
          // Not all of it is known: its letters say about how long it is.
          estimated = true;
          try {
            lengths.lettersOf ??= await ref.watch(
              recitationLettersProvider.future,
            );
          } on Object catch (e) {
            AppLogger.debug('No text to estimate with (${e.runtimeType})');
            return null;
          }
          length = await known(entry);
          if (length == null) return null;
        }
        entries[entry.id] = length;
        total += length;
      }
      return (total: total, entries: entries, estimated: estimated);
    });

/// The length of [items] together. Null when one of them is not known and
/// there is no text to estimate it with.
Duration? _sum(List<RecitationItem> items, ClipLengths lengths) {
  var sum = Duration.zero;
  for (final item in items) {
    final length = lengths.lengthOf(item);
    if (length == null || (length.estimated && lengths.lettersOf == null)) {
      return null;
    }
    sum += length.length;
  }
  return sum;
}
