import 'dart:convert';
import 'dart:io' show ZLibDecoder;
import 'dart:typed_data';

/// One file inside a zip archive, as its central directory places it.
///
/// [start] is where its local header begins and [end] where the next file's
/// begins (or the central directory), so the bytes `start` to `end - 1`
/// hold the whole file, its header included.
typedef ZipEntry = ({String name, int start, int end, int size, int method});

/// A part of an archive to download on its own: the bytes [start] to
/// [end] inclusive, which hold [entries] whole.
typedef ZipRange = ({int start, int end, List<ZipEntry> entries});

/// Reads a zip archive's file list from its tail, and the files out of any
/// downloaded part of it, so a large archive can come down in parts that
/// are each usable as soon as they arrive.
///
/// Only what the Mushaf's archives use is read: no zip64, no encryption,
/// files stored or deflated, sizes in the central directory.
abstract final class ZipRanges {
  /// The end-of-directory record's signature, `PK\x05\x06`.
  static const int _endSignature = 0x06054b50;

  /// A central directory entry's signature, `PK\x01\x02`.
  static const int _entrySignature = 0x02014b50;

  /// A local file header's signature, `PK\x03\x04`.
  static const int _localSignature = 0x04034b50;

  /// How many bytes of the archive's end hold its directory: 723 entries
  /// take about 42 KB.
  static const int tailBytes = 128 * 1024;

  /// Deflate, the one compression the archives use besides storing.
  static const int deflated = 8;

  /// The files listed in [tail], the last bytes of an archive of [length]
  /// bytes. Throws a [FormatException] when [tail] does not hold the whole
  /// directory.
  static List<ZipEntry> entries(Uint8List tail, int length) {
    final data = ByteData.sublistView(tail);
    final base = length - tail.length;
    var end = -1;
    for (var at = tail.length - 22; at >= 0; at--) {
      if (data.getUint32(at, Endian.little) == _endSignature) {
        end = at;
        break;
      }
    }
    if (end < 0) throw const FormatException('No zip directory end');
    final count = data.getUint16(end + 10, Endian.little);
    final directory = data.getUint32(end + 16, Endian.little);
    var at = directory - base;
    if (at < 0) throw const FormatException('Zip directory beyond the tail');
    final found = <({String name, int start, int size, int method})>[];
    for (var i = 0; i < count; i++) {
      if (data.getUint32(at, Endian.little) != _entrySignature) {
        throw const FormatException('Broken zip directory');
      }
      final method = data.getUint16(at + 10, Endian.little);
      final size = data.getUint32(at + 20, Endian.little);
      final nameLength = data.getUint16(at + 28, Endian.little);
      final extraLength = data.getUint16(at + 30, Endian.little);
      final commentLength = data.getUint16(at + 32, Endian.little);
      final start = data.getUint32(at + 42, Endian.little);
      final name = utf8.decode(tail.sublist(at + 46, at + 46 + nameLength));
      found.add((name: name, start: start, size: size, method: method));
      at += 46 + nameLength + extraLength + commentLength;
    }
    found.sort((a, b) => a.start.compareTo(b.start));
    return [
      for (var i = 0; i < found.length; i++)
        (
          name: found[i].name,
          start: found[i].start,
          end: i + 1 < found.length ? found[i + 1].start : directory,
          size: found[i].size,
          method: found[i].method,
        ),
    ];
  }

  /// [wanted] in parts of at most about [target] bytes, each a run of files
  /// that lie next to each other in the archive. Files not wanted are
  /// downloaded with the run only when together they take at most [gap]
  /// bytes between two wanted ones (the small per-surah files between the
  /// pages); a larger stretch ends the part, so pages already on the device
  /// are not downloaded again.
  static List<ZipRange> ranges(
    List<ZipEntry> all,
    bool Function(ZipEntry entry) wanted, {
    int target = 4 * 1024 * 1024,
    int gap = 64 * 1024,
  }) {
    final parts = <ZipRange>[];
    var run = <ZipEntry>[];
    var skipped = 0;
    void close() {
      if (run.isEmpty) return;
      parts.add((start: run.first.start, end: run.last.end - 1, entries: run));
      run = [];
    }

    for (final entry in all) {
      if (!wanted(entry)) {
        if (run.isNotEmpty) skipped += entry.end - entry.start;
        continue;
      }
      if (run.isNotEmpty &&
          (skipped > gap || entry.end - run.first.start > target)) {
        close();
      }
      skipped = 0;
      run.add(entry);
    }
    close();
    return parts;
  }

  /// The contents of [entry], read from [part], the archive's bytes from
  /// [partStart] on; null when the part does not hold it as the directory
  /// says.
  static List<int>? read(Uint8List part, int partStart, ZipEntry entry) {
    final at = entry.start - partStart;
    if (at < 0 || at + 30 > part.length) return null;
    final data = ByteData.sublistView(part);
    if (data.getUint32(at, Endian.little) != _localSignature) return null;
    final nameLength = data.getUint16(at + 26, Endian.little);
    final extraLength = data.getUint16(at + 28, Endian.little);
    final from = at + 30 + nameLength + extraLength;
    if (from + entry.size > part.length) return null;
    final bytes = Uint8List.sublistView(part, from, from + entry.size);
    return switch (entry.method) {
      0 => bytes,
      deflated => ZLibDecoder(raw: true).convert(bytes),
      _ => null,
    };
  }

  /// [entries] as JSON, to keep with the downloaded parts.
  static String encode(List<ZipEntry> entries) => jsonEncode([
    for (final entry in entries)
      [entry.name, entry.start, entry.end, entry.size, entry.method],
  ]);

  /// [entries] back from [encode].
  static List<ZipEntry> decode(String json) =>
      fromRows(jsonDecode(json) as List<dynamic>);

  /// [entries] from the rows of [encode], once read as JSON.
  static List<ZipEntry> fromRows(List<dynamic> rows) => [
    for (final row in rows)
      if (row case [
        final String name,
        final int start,
        final int end,
        final int size,
        final int method,
      ])
        (name: name, start: start, end: end, size: size, method: method),
  ];
}
