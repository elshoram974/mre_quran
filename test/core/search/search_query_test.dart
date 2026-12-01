import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/search/search_query.dart';

final _query = NotifierProvider.autoDispose<SearchQuery, String>(
  SearchQuery.new,
);

/// A container whose query is kept alive and whose every value is recorded.
(ProviderContainer, List<String>) _container() {
  final container = ProviderContainer();
  final seen = <String>[];
  container.listen(_query, (_, next) => seen.add(next));
  return (container, seen);
}

void main() {
  // The widget tester's clock is fake, so the pause is stepped through.
  testWidgets('typing is searched once it pauses, the last text only', (
    tester,
  ) async {
    final (container, seen) = _container();
    addTearDown(container.dispose);
    final query = container.read(_query.notifier);
    query
      ..type('س')
      ..type('سب')
      ..type('سبح');
    await tester.pump(searchPause ~/ 2);
    expect(container.read(_query), '');
    query.type('سبحان');
    await tester.pump(searchPause ~/ 2);
    expect(container.read(_query), '', reason: 'each letter waits again');
    await tester.pump(searchPause ~/ 2);
    expect(container.read(_query), 'سبحان');
    expect(seen, ['سبحان']);
  });

  testWidgets('clearing the field takes effect at once', (tester) async {
    final (container, seen) = _container();
    addTearDown(container.dispose);
    final query = container.read(_query.notifier)..type('الله');
    await tester.pump(searchPause);
    query
      ..type('الل')
      ..type('');
    expect(container.read(_query), '');
    // The text typed before the field was cleared never comes back.
    await tester.pump(searchPause * 2);
    expect(seen, ['الله', '']);
  });

  testWidgets('a submitted query is searched at once', (tester) async {
    final (container, seen) = _container();
    addTearDown(container.dispose);
    container.read(_query.notifier)
      ..type('ذكر')
      ..submit('ذكر 2');
    expect(container.read(_query), 'ذكر 2');
    await tester.pump(searchPause * 2);
    expect(seen, ['ذكر 2']);
  });

  testWidgets('a query dropped while typing leaves no timer behind', (
    tester,
  ) async {
    final container = ProviderContainer();
    container.read(_query.notifier).type('دعاء');
    container.dispose();
    // A pending timer would fail the test when it ends.
    await tester.pump(searchPause * 2);
  });
}
