import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/adhan/data/ios_adhan_sounds.dart';

void main() {
  late Directory library;
  setUp(() => library = Directory.systemTemp.createTempSync('ios_sounds'));
  tearDown(() => library.deleteSync(recursive: true));

  /// Every bundled sound is [version] repeated over four bytes.
  LibraryIosAdhanSounds installer(int version) => LibraryIosAdhanSounds(
    library: () async => library,
    load: (key) async =>
        ByteData.sublistView(Uint8List.fromList([version, 0, 0, version])),
  );

  File sound(String name) => File('${library.path}/Sounds/$name');

  test('puts every sound where iOS plays them from', () async {
    expect(await installer(1).install(), isTrue);
    expect(sound('adhan_regular.caf').readAsBytesSync(), [1, 0, 0, 1]);
    expect(sound('adhan_fajr.caf').existsSync(), isTrue);
  });

  test('a sound edited to the same size is installed again', () async {
    await installer(1).install();
    await installer(2).install();
    expect(sound('adhan_regular.caf').readAsBytesSync(), [2, 0, 0, 2]);
    expect(sound('adhan_fajr.caf').readAsBytesSync(), [2, 0, 0, 2]);
  });

  test('sounds already in place are not written again', () async {
    await installer(1).install();
    final file = sound('adhan_regular.caf');
    final written = file.lastModifiedSync();
    file.setLastModifiedSync(DateTime(2020));
    await installer(1).install();
    expect(file.lastModifiedSync(), DateTime(2020));
    expect(written, isNotNull);
  });

  test('says so when the sounds cannot be put in place', () async {
    final failing = LibraryIosAdhanSounds(
      library: () async => throw const FileSystemException('no library'),
    );
    expect(await failing.install(), isFalse);
  });
}
