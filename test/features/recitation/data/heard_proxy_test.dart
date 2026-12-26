import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/data/heard_file.dart';
import 'package:mre_quran/features/recitation/data/heard_proxy.dart';
import 'package:mre_quran/features/recitation/domain/heard_ranges.dart';

void main() {
  final audio = List<int>.generate(1000, (i) => i % 251);
  late Directory folder;
  late File target;
  late HeardProxy proxy;
  late List<(int, int?)> asked;
  var online = true;
  var saved = 0;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('heard');
    target = File('${folder.path}/r/002000.mp3');
    asked = [];
    online = true;
    saved = 0;
    proxy = HeardProxy(
      onSaved: () => saved++,
      open: (url, start, end) async {
        if (!online) throw const SocketException('offline');
        asked.add((start, end));
        return (
          offset: start,
          length: audio.length,
          body: Stream.value(audio.sublist(start, end ?? audio.length)),
        );
      },
    );
  });
  tearDown(() async {
    await proxy.close();
    await folder.delete(recursive: true);
  });

  Future<List<int>> play(Uri address, [String? range]) async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(address);
      if (range != null) request.headers.set('range', range);
      final response = await request.close();
      return [await for (final chunk in response) ...chunk];
    } finally {
      client.close(force: true);
    }
  }

  test('runs that touch are joined', () {
    final ranges = HeardRanges([(start: 5, end: 10), (start: 0, end: 5)]);
    expect(ranges.runs, [(start: 0, end: 10)]);
    expect(ranges.covers(10), isTrue);
    expect(ranges.add((start: 20, end: 30)).nextAfter(10), 20);
  });

  test('what was heard from the middle is kept, and only the rest is asked '
      'for later', () async {
    final address = await proxy.addressOf(Uri.parse('https://h/2.mp3'), target);
    expect(await play(address, 'bytes=600-'), audio.sublist(600));
    expect(await target.exists(), isFalse);

    online = false;
    expect(await play(address, 'bytes=700-799'), audio.sublist(700, 800));

    online = true;
    asked.clear();
    expect(await play(address), audio);
    expect(asked, [(0, 600)]);
    // The last byte reaches the player a moment before the file is saved.
    for (var i = 0; i < 100 && saved == 0; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(await target.readAsBytes(), audio);
    expect(saved, 1);
    expect(
      await File('${target.path}${HeardFile.noteSuffix}').exists(),
      isFalse,
    );
  });

  test('a later run of the app still has what was heard', () async {
    final url = Uri.parse('https://h/2.mp3');
    await play(await proxy.addressOf(url, target), 'bytes=0-99');
    final again = await HeardFile.open(target);
    expect(again.length, audio.length);
    expect(again.ranges.runs, [(start: 0, end: 100)]);
  });
}
