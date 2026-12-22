import 'package:meta/meta.dart';

import '../../quran_index/domain/quran_metadata.dart';
import 'recitation_item.dart';
import 'reciter.dart';

/// How the last recitation was queued.
enum LastPlayedKind {
  /// The whole surah, going on into the next ones.
  surah,

  /// A run of ayahs: from [LastPlayed.ayah] to [LastPlayed.endAyah] (of
  /// [LastPlayed.endSurah] when the run crosses surahs), or to the end of the
  /// surah and on when that is null.
  ayahRange,
}

/// What the person heard last and where, kept on the device so the Listen tab
/// can offer to go on. Ayahs are in Hafs numbering, the numbering of the clips.
@immutable
class LastPlayed {
  /// Creates a record.
  const LastPlayed({
    required this.reciterId,
    required this.kind,
    required this.surah,
    required this.ayah,
    this.endAyah,
    this.endSurah,
    this.positionMs = 0,
    this.title,
    this.playlistId,
    this.entryId,
    this.secondHalf = false,
  });

  /// The record of the recitation [queue] is playing at [item], [position]
  /// into it; null when [item] is not part of [queue].
  static LastPlayed? ofQueue(
    RecitationQueue queue,
    RecitationItem item,
    Duration position,
  ) {
    if (queue.isEmpty) return null;
    final secondHalf =
        item.reciter.isSurahRecording && item.half == AyahHalf.second;
    final playlistId = queue.playlistId;
    if (playlistId != null) {
      // A playlist: where it was, and which entry, to rebuild it from the
      // playlist itself.
      return LastPlayed(
        reciterId: item.reciter.id,
        kind: LastPlayedKind.ayahRange,
        surah: item.surah,
        ayah: item.ayah,
        positionMs: position.inMilliseconds,
        title: queue.title,
        playlistId: playlistId,
        entryId: item.entryId,
        secondHalf: secondHalf,
      );
    }
    if (!_isOneRun(queue)) {
      // A hand-made list: only where it was is kept, as a run of its surah,
      // without the list's name.
      return LastPlayed(
        reciterId: item.reciter.id,
        kind: LastPlayedKind.ayahRange,
        surah: item.surah,
        ayah: item.ayah,
        positionMs: position.inMilliseconds,
        secondHalf: secondHalf,
      );
    }
    final first = queue.items.first;
    final last = queue.items.last;
    final whole = queue.continuesToNextSurah && first.ayah <= 1;
    // A run with an end of its own keeps it, in whichever surah it is.
    final bounded = !whole && !queue.continuesToNextSurah;
    return LastPlayed(
      reciterId: item.reciter.id,
      kind: whole ? LastPlayedKind.surah : LastPlayedKind.ayahRange,
      surah: item.surah,
      ayah: item.ayah,
      endAyah: bounded ? last.ayah : null,
      endSurah: bounded && last.surah != item.surah ? last.surah : null,
      positionMs: position.inMilliseconds,
      title: queue.title,
      secondHalf: secondHalf,
    );
  }

  /// Whether the items follow each other in the Quran: each is the next ayah
  /// of the surah, or the first of the next surah.
  static bool _isOneRun(RecitationQueue queue) {
    for (var i = 1; i < queue.length; i++) {
      final before = queue.items[i - 1];
      final item = queue.items[i];
      final sameSurah =
          item.surah == before.surah && item.ayah == before.ayah + 1;
      final nextSurah = item.surah == before.surah + 1 && item.ayah == 1;
      if (!sameSurah && !nextSurah) return false;
    }
    return true;
  }

  /// The reciter's [Reciter.id].
  final String reciterId;

  /// How it was queued.
  final LastPlayedKind kind;

  /// Surah number, 1-114.
  final int surah;

  /// The ayah being heard (the basmala is part of ayah 1). Records saved
  /// before that may hold 0, read as ayah 1.
  final int ayah;

  /// For an ayah range, its last ayah; null to go to the end of the surah.
  final int? endAyah;

  /// The surah of [endAyah] when it is after [surah]; null for the same surah
  /// (and in records saved before runs across surahs were kept).
  final int? endSurah;

  /// How far into the recording it was, in milliseconds.
  final int positionMs;

  /// The playlist's name, when it had one.
  final String? title;

  /// The id of the playlist it was played from, or null.
  final String? playlistId;

  /// For a playlist, the id of the entry being heard; null when unknown (a
  /// record from before entries had ids).
  final String? entryId;

  /// Whether it was in the second part of an ayah that a recording of a whole
  /// surah says as two, so [positionMs] counts from that part.
  final bool secondHalf;

  /// The same place without the playlist: what is left when the playlist was
  /// deleted or changed (its surah and ayah, with no name).
  LastPlayed withoutPlaylist() => LastPlayed(
    reciterId: reciterId,
    kind: kind,
    surah: surah,
    ayah: ayah,
    endAyah: endAyah,
    endSurah: endSurah,
    positionMs: positionMs,
    secondHalf: secondHalf,
  );

  /// How far into the recording it was.
  Duration get position => Duration(milliseconds: positionMs);

  /// The ayah being heard, or null for an old record that holds none.
  AyahRef? get ayahRef => ayah < 1 ? null : AyahRef(surah, ayah);

  /// The queue to play to go on from here with [reciter]: the recordings from
  /// the one heard last, so playing it from the start of that recording.
  /// [ayahCount] is the Hafs ayah count of a surah. Null when the record does
  /// not fit the surahs.
  RecitationQueue? queue(
    Reciter reciter,
    HafsAyahCount ayahCount, {
    required int surahCount,
  }) {
    if (surah < 1 || surah > surahCount) return null;
    final count = ayahCount(surah);
    final from = ayah.clamp(1, count);
    return switch (kind) {
      LastPlayedKind.surah => RecitationQueue.forSurah(
        reciter,
        surah,
        ayahCount,
        continueIntoNext: true,
        title: title,
      ),
      LastPlayedKind.ayahRange when endAyah == null => RecitationQueue.fromAyah(
        reciter,
        AyahRef(surah, from),
        ayahCount,
        continueIntoNext: true,
        title: title,
      ),
      LastPlayedKind.ayahRange => RecitationQueue.forRange(
        reciter,
        AyahRef(surah, from),
        _end(from, ayahCount, surahCount),
        ayahCount,
        title: title,
      ),
    };
  }

  /// The last ayah of a bounded run that is resumed at [from].
  AyahRef _end(int from, HafsAyahCount ayahCount, int surahCount) {
    final last = (endSurah ?? surah).clamp(surah, surahCount);
    return AyahRef(
      last,
      endAyah!.clamp(last == surah ? from : 1, ayahCount(last)),
    );
  }

  /// The index in [queue] of the recording this record stopped at.
  int indexIn(RecitationQueue queue) {
    final i = queue.items.indexWhere(
      (item) => item.surah == surah && item.ayah == ayah.clamp(1, 1 << 20),
    );
    return i < 0 ? 0 : i;
  }

  /// Whether [other] is the same record.
  @override
  bool operator ==(Object other) =>
      other is LastPlayed &&
      other.reciterId == reciterId &&
      other.kind == kind &&
      other.surah == surah &&
      other.ayah == ayah &&
      other.endAyah == endAyah &&
      other.endSurah == endSurah &&
      other.positionMs == positionMs &&
      other.title == title &&
      other.playlistId == playlistId &&
      other.entryId == entryId &&
      other.secondHalf == secondHalf;

  @override
  int get hashCode => Object.hash(
    reciterId,
    kind,
    surah,
    ayah,
    endAyah,
    endSurah,
    positionMs,
    title,
    playlistId,
    entryId,
    secondHalf,
  );

  @override
  String toString() => 'LastPlayed($reciterId $kind $surah:$ayah @$positionMs)';
}
