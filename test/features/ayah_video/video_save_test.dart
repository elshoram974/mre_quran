import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/ayah_video/data/video_exporter.dart';

/// Saving a made video to the phone: by the phone's own code into Downloads,
/// and where that code is older, by the file's path.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('net.mrecode.mre_quran/ayah_video');

  late Directory dir;
  late File film;
  late List<MethodCall> calls;

  /// Whether the phone's code saves into Downloads itself.
  late bool current;
  Object? answer;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('video_save');
    film = File('${dir.path}/film.mp4')..writeAsBytesSync([1, 2, 3]);
    calls = [];
    current = false;
    answer = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'saveToDownloads' && !current) {
            throw MissingPluginException();
          }
          calls.add(call);
          return answer;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    dir.deleteSync(recursive: true);
  });

  PlatformVideoExporter saving(Directory? downloads) =>
      PlatformVideoExporter(downloads: () async => downloads);

  File written() => File('${dir.path}/Download/Mushafi/a.mp4');

  test("the phone's code saves into the app's folder", () async {
    current = true;
    final exporter = saving(Directory('${dir.path}/Download'));
    answer = 'downloads';
    expect(
      await exporter.saveToPhone(film.path, 'a.mp4'),
      SavedPlace.downloads,
    );
    expect(calls.single.arguments, {
      'path': film.path,
      'name': 'a.mp4',
      'folder': 'Mushafi',
    });
    // Before Android 10 the person picks, or does not.
    answer = 'phone';
    expect(await exporter.saveToPhone(film.path, 'a.mp4'), SavedPlace.phone);
    answer = null;
    expect(await exporter.saveToPhone(film.path, 'a.mp4'), isNull);
    expect(written().existsSync(), isFalse);
  });

  test('older code is written for, by the path', () async {
    final exporter = saving(Directory('${dir.path}/Download'));
    expect(
      await exporter.saveToPhone(film.path, 'a.mp4'),
      SavedPlace.downloads,
    );
    expect(written().readAsBytesSync(), [1, 2, 3]);
    // The same video again is written over.
    expect(
      await exporter.saveToPhone(film.path, 'a.mp4'),
      SavedPlace.downloads,
    );
    expect(calls, isEmpty);
  });

  test('where the path is refused the older code keeps it', () async {
    // A file where the folder would be, so nothing can be made there.
    final exporter = saving(Directory(film.path));
    expect(await exporter.saveToPhone(film.path, 'a.mp4'), SavedPlace.phone);
    expect(calls.single.method, 'saveToPhone');
    answer = false;
    expect(await exporter.saveToPhone(film.path, 'a.mp4'), isNull);
  });

  test('a copy that fails leaves nothing behind', () async {
    final exporter = saving(Directory('${dir.path}/Download'));
    expect(
      await exporter.saveToPhone('${dir.path}/gone.mp4', 'a.mp4'),
      SavedPlace.phone,
    );
    expect(written().existsSync(), isFalse);
  });

  test(
    'with no Downloads folder, as on an iPhone, the phone keeps it',
    () async {
      expect(
        await saving(null).saveToPhone(film.path, 'a.mp4'),
        SavedPlace.phone,
      );
      expect(calls.single.method, 'saveToPhone');
    },
  );
}
