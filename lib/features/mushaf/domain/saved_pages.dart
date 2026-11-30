import 'dart:typed_data';

import 'package:meta/meta.dart';

/// Pages that follow one another, from [first] to [last], both counted.
typedef PageRun = ({int first, int last});

/// Which printed pages of a reading are on the device, so they open without
/// the internet, and how much room their files take there.
///
/// A page counts once both of its files are there; [bytes] counts every page
/// file, whole page or not, as that is what deleting them frees.
@immutable
class SavedPages {
  /// Creates the record of [pages] (1-based; others are ignored) out of
  /// [pageCount], whose files take [bytes].
  factory SavedPages({
    required int pageCount,
    Iterable<int> pages = const [],
    int bytes = 0,
  }) {
    final flags = Uint8List(pageCount);
    var count = 0;
    for (final page in pages) {
      if (page < 1 || page > pageCount || flags[page - 1] == 1) continue;
      flags[page - 1] = 1;
      count++;
    }
    return SavedPages._(flags, count, bytes);
  }

  SavedPages._(this._flags, this.count, this.bytes);

  /// One flag per page, index 0 for page 1: 1 when the page is saved.
  final Uint8List _flags;

  /// How many pages are on the device.
  final int count;

  /// Bytes the reading's page files take on the device.
  final int bytes;

  /// How many pages the reading has.
  int get pageCount => _flags.length;

  /// Whether no page is on the device.
  bool get isEmpty => count == 0;

  /// Whether every page is on the device.
  bool get complete => pageCount > 0 && count >= pageCount;

  /// Share of the pages on the device, 0–1.
  double get fraction => pageCount == 0 ? 0 : count / pageCount;

  /// Whether [page] is on the device.
  bool contains(int page) =>
      page >= 1 && page <= pageCount && _flags[page - 1] == 1;

  /// How many of the pages [first] to [last] are on the device.
  int countIn(int first, int last) {
    var found = 0;
    for (var page = first; page <= last; page++) {
      if (contains(page)) found++;
    }
    return found;
  }

  /// The first page from [first] to [last] that is on the device, or null.
  int? firstIn(int first, int last) {
    for (var page = first; page <= last; page++) {
      if (contains(page)) return page;
    }
    return null;
  }

  /// The saved page closest to [page], [page] itself not counted; between
  /// two as close, the one before it, as the page store's own search
  /// (`SvgPageStore.nearestOnDevice`) chooses, so both always name the same
  /// page. Null when no other page is saved.
  int? nearest(int page) {
    for (var step = 1; step < pageCount; step++) {
      if (contains(page - step)) return page - step;
      if (contains(page + step)) return page + step;
    }
    return null;
  }

  /// The saved pages as runs of pages that follow one another, in order.
  late final List<PageRun> runs = List.unmodifiable(() sync* {
    int? start;
    for (var page = 1; page <= pageCount + 1; page++) {
      if (contains(page)) {
        start ??= page;
      } else if (start != null) {
        yield (first: start, last: page - 1);
        start = null;
      }
    }
  }());

  /// A copy with [page] saved, its files having added [bytes].
  SavedPages withPage(int page, {int bytes = 0}) {
    if (contains(page) || page < 1 || page > pageCount) return this;
    final flags = Uint8List.fromList(_flags);
    flags[page - 1] = 1;
    return SavedPages._(flags, count + 1, this.bytes + bytes);
  }

  @override
  bool operator ==(Object other) {
    if (other is! SavedPages ||
        other.count != count ||
        other.bytes != bytes ||
        other.pageCount != pageCount) {
      return false;
    }
    for (var i = 0; i < _flags.length; i++) {
      if (other._flags[i] != _flags[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(count, bytes, pageCount);

  @override
  String toString() => 'SavedPages($count of $pageCount, $bytes bytes)';
}
