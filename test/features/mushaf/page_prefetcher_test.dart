import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/application/page_prefetcher.dart';
import 'package:mre_quran/features/mushaf/data/svg_page_store.dart';

void main() {
  test('fetches several pages at once, nearest first', () async {
    final store = _GatedPageStore();
    PagePrefetcher(store).around(page: 10, pageCount: 604);
    expect(store.started, [11, 12, 13]);
    store.gates[11]!.complete();
    await store.fourthStarted.future;
    expect(store.started, [11, 12, 13, 14]);
    for (final gate in store.gates.values) {
      if (!gate.isCompleted) gate.complete();
    }
  });

  test(
    'one failed page does not stop the rest, but offline gives up',
    () async {
      final store = _MemoryPageStore(failing: {12});
      PagePrefetcher(store).around(page: 10, pageCount: 604);
      await pumpEventQueue();
      expect(
        store.started,
        unorderedEquals([11, 12, 13, 14, 15, 16, 17, 18, 9, 8]),
      );

      final offline = _MemoryPageStore(offline: true);
      PagePrefetcher(offline).around(page: 300, pageCount: 604);
      await pumpEventQueue();
      expect(
        offline.started.length,
        lessThan(10),
        reason: 'gave up, not 10 tries',
      );
    },
  );

  test('a newer request replaces an older one', () async {
    final store = _MemoryPageStore();
    PagePrefetcher(store)
      ..around(page: 10, pageCount: 604)
      ..around(page: 100, pageCount: 604);
    await pumpEventQueue();
    expect(
      store.started,
      containsAll([101, 102, 103, 104, 105, 106, 107, 108, 99, 98]),
    );
    expect(store.started.where((page) => page > 14 && page < 90), isEmpty);
  });

  test('stays inside the Mushaf at its first and last pages', () async {
    final store = _MemoryPageStore();
    PagePrefetcher(store).around(page: 604, pageCount: 604);
    await pumpEventQueue();
    expect(store.started, unorderedEquals([603, 602]));
  });
}

/// Answers every page at once, from memory, so neither the disk nor a
/// timer decides what the prefetcher asks for next: once the event queue is
/// drained, the prefetcher has done all it will.
class _MemoryPageStore extends Fake implements SvgPageStore {
  _MemoryPageStore({this.failing = const {}, this.offline = false});

  /// Pages whose download fails, as a missing file would.
  final Set<int> failing;

  /// Whether every download fails, as without the internet.
  final bool offline;

  /// The pages asked for, in order.
  final started = <int>[];

  @override
  Future<void> fetch(int page) async {
    started.add(page);
    final uri = Uri.parse('https://example.test/pages/$page.svg');
    if (offline) throw PageDownloadException(uri, 'offline');
    if (failing.contains(page)) throw PageDownloadException(uri, 'HTTP 404');
  }
}

/// Holds the first batch at the store boundary so disk timing cannot decide
/// which page the scheduler starts next.
class _GatedPageStore extends Fake implements SvgPageStore {
  final started = <int>[];
  final gates = <int, Completer<void>>{};
  final fourthStarted = Completer<void>();

  @override
  Future<void> fetch(int page) {
    started.add(page);
    if (started.length == 4) fourthStarted.complete();
    if (started.length > 4) return Future<void>.value();
    return (gates[page] = Completer<void>()).future;
  }
}
