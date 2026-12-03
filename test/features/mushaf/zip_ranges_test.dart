import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/data/zip_ranges.dart';

/// A zip of [files], the last one stored and the others deflated.
Uint8List zipOf(Map<String, String> files) {
  final archive = Archive();
  final names = files.keys.toList();
  for (final name in names) {
    final file = ArchiveFile.bytes(name, utf8.encode(files[name]!));
    if (name == names.last) file.compression = CompressionType.none;
    archive.add(file);
  }
  return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
}

void main() {
  final files = {
    for (var page = 1; page <= 6; page++)
      'svg/${page.toString().padLeft(3, '0')}.svg': 'page $page ' * (50 * page),
  };
  final zip = zipOf(files);

  test('lists the files from the end of the archive, in their order, each '
      'running to the next', () {
    final entries = ZipRanges.entries(
      Uint8List.sublistView(zip, zip.length - 600),
      zip.length,
    );
    expect([for (final entry in entries) entry.name], files.keys);
    expect(entries.first.start, 0);
    for (var i = 0; i + 1 < entries.length; i++) {
      expect(entries[i].end, entries[i + 1].start);
    }
    expect(
      {for (final entry in entries) entry.method},
      {0, ZipRanges.deflated},
    );
  });

  test('a tail that misses part of the list is refused', () {
    expect(
      () => ZipRanges.entries(
        Uint8List.sublistView(zip, zip.length - 100),
        zip.length,
      ),
      throwsFormatException,
    );
  });

  test('every file comes out whole from the part that holds it', () {
    final entries = ZipRanges.entries(zip, zip.length);
    final parts = ZipRanges.ranges(entries, (_) => true, target: 300);
    expect(parts.length, greaterThan(1));
    for (final part in parts) {
      final bytes = Uint8List.sublistView(zip, part.start, part.end + 1);
      for (final entry in part.entries) {
        expect(
          utf8.decode(ZipRanges.read(bytes, part.start, entry)!),
          files[entry.name],
        );
      }
    }
  });

  test('files not wanted are never read, and a large stretch of them splits the runs', () {
    final entries = ZipRanges.entries(zip, zip.length);
    bool wanted(ZipEntry entry) => entry.name != 'svg/003.svg';
    // A small file between two wanted ones comes down with them.
    final joined = ZipRanges.ranges(entries, wanted);
    expect(joined, hasLength(1));
    expect(joined.single.entries, hasLength(5));
    expect((joined.single.start, joined.single.end), (0, entries.last.end - 1));
    // A larger one ends the part.
    final parts = ZipRanges.ranges(entries, wanted, gap: 10);
    expect(parts, hasLength(2));
    expect(
      [for (final entry in parts.first.entries) entry.name],
      ['svg/001.svg', 'svg/002.svg'],
    );
    expect(parts.first.end, entries[2].start - 1);
    expect(parts.last.start, entries[3].start);
  });

  test('a part that does not hold the file gives nothing', () {
    final entries = ZipRanges.entries(zip, zip.length);
    final cut = Uint8List.sublistView(zip, 0, entries[1].start + 10);
    expect(ZipRanges.read(cut, 0, entries[0]), isNotNull);
    expect(ZipRanges.read(cut, 0, entries[1]), isNull);
    expect(ZipRanges.read(Uint8List(64), 0, entries[0]), isNull);
  });

  test('the list is kept and read back as it was', () {
    final entries = ZipRanges.entries(zip, zip.length);
    expect(ZipRanges.decode(ZipRanges.encode(entries)), entries);
  });
}
