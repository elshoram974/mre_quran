import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:meta/meta.dart';

import '../domain/svg_manifest.dart';
import '../domain/svg_page.dart';
import 'pack_downloader.dart';
import 'svg_page_compiler.dart';
import 'svg_page_parser.dart';
import 'zip_ranges.dart';

/// Downloads a URL. Injected so tests run offline.
typedef Fetch = Future<Uint8List> Function(Uri uri);

/// Downloads the bytes [start] to [end] (inclusive) of a URL. Injected so
/// tests run offline.
typedef FetchRange = Future<Uint8List> Function(Uri uri, int start, int end);

/// Raised when a page file could not be downloaded or failed its checksum.
class PageDownloadException implements Exception {
  /// Creates the exception for [uri]. [unreachable] says the server could
  /// not be reached at all (see [isUnreachable]).
  const PageDownloadException(
    this.uri,
    this.reason, {
    this.unreachable = false,
  });

  /// What was requested.
  final Uri uri;

  /// Why it failed.
  final String reason;

  /// Whether the server could not be reached: no connection, or one that
  /// dropped or timed out.
  final bool unreachable;

  @override
  String toString() => 'PageDownloadException($uri): $reason';
}

/// Whether [error], raised while getting a page, means the page server could
/// not be reached: no internet, or a connection that dropped or timed out.
/// The server answering with an error, or a file failing its checksum, is
/// not: the internet is there.
bool isUnreachable(Object error) => switch (error) {
  PageDownloadException(:final unreachable) => unreachable,
  SocketException() ||
  TimeoutException() ||
  HttpException() ||
  TlsException() => true,
  _ => false,
};

/// Keeps the printed Mushaf's page files on the device.
///
/// A page's two files (SVG artwork, ayah-polygon JSON) are downloaded the
/// first time the page is needed, checked against the SHA-256 in the
/// manifest, and kept gzip-compressed, so pages work offline once seen and
/// the whole Mushaf takes about a quarter of its download size. A file that
/// fails its checksum is never kept or shown.
///
/// The offline pack comes from two archives (every page's SVG, every page's
/// JSON), fetched by the system downloader, which keeps going when the app is
/// closed. They are not fetched whole: each is read in parts of about 4 MB
/// (HTTP ranges, planned from the archive's own file list), so every part is
/// a set of whole page files that are kept as soon as it arrives, while the
/// next parts are still coming down. [install] takes every page file out of
/// the parts that have arrived, checks it against the manifest, and
/// compresses it like any other page. The archives' file lists are bundled
/// with the app too, so the parts are planned, and handed to the system to
/// fetch when it can, with no connection.
class SvgPageStore {
  /// Creates a store under [root] for the pages of [manifest], downloading
  /// with [fetch]. `ordered` says the edition draws its script line by
  /// line (the edition's `linesInDrawingOrder`). `index` reads the bundled
  /// file lists of its archives (`tool/build_svg_index.py`), for planning a
  /// download without a connection.
  SvgPageStore({
    required this._root,
    required this._manifest,
    Fetch? fetch,
    FetchRange? fetchRange,
    this._ordered = true,
    this._downloadLimit = const Duration(minutes: 2),
    this._index,
  }) : _fetch = fetch ?? download,
       _fetchRange = fetchRange ?? downloadRange;

  final Future<Directory> Function() _root;
  final bool _ordered;
  final Future<SvgManifest> Function() _manifest;
  final Fetch _fetch;
  final FetchRange _fetchRange;
  final Future<String> Function()? _index;

  /// The longest an archive's file list is waited for when a bundled one can
  /// be used instead, so a connection that leads nowhere holds no download.
  static const Duration _listWait = Duration(seconds: 8);

  /// The longest a page's files may take to come down. A download that has
  /// not finished by then fails as unreachable, so it never holds the page
  /// (see [fetch]) for good.
  final Duration _downloadLimit;
  final Map<int, Future<void>> _inFlight = {};

  /// Pages being prepared, and those waiting for a place.
  int _busy = 0;
  final List<Completer<void>> _waiting = [];

  /// How many pages are prepared at the same time.
  static const int _preparing = 2;

  static const List<String> _extensions = ['svg', 'json'];
  static const String _packed = '.gz';
  static const String _archives = 'pack';

  /// Folder of each archive's file list, by its SHA-256.
  static const String _indexes = 'index';

  /// Joins an archive's name and the range of one of its parts in the
  /// part's file name: `hafs-kfqc-svg.zip@0-4194303`.
  static const String _partMark = '@';

  /// The folder everything Mushaf is kept in. Pack paths are relative to it.
  Future<Directory> directory() async =>
      Directory('${(await _root()).path}/mushaf');

  Future<String> _folder() async {
    final manifest = await _manifest();
    return '${(await directory()).path}/svg/${manifest.edition}';
  }

  /// Page [page], ready to paint with its lines spread for a page [stretch]
  /// times as tall: downloaded if the device does not have it, then read,
  /// checked and compiled off the main isolate.
  Future<SvgPagePicture> page(int page, {double stretch = 1}) async {
    await fetch(page);
    final manifest = await _manifest();
    final entry = manifest.entry(page);
    final folder = await _folder();
    // A local, so the isolate is sent the flag and not the store.
    final ordered = _ordered;
    final decoded = await _inTurn(
      () => Isolate.run(
        () => _decode(folder, page, entry, stretch, ordered: ordered),
      ),
    );
    if (decoded == null) {
      // The files on the device no longer match: drop them, so the next try
      // downloads them again.
      await _delete(folder, page);
      throw PageDownloadException(manifest.url(page, 'svg'), 'damaged file');
    }
    return decoded;
  }

  /// Whether both files of [page] are on the device, so it opens offline.
  Future<bool> isOnDevice(int page) async {
    final folder = await _folder();
    for (final extension in _extensions) {
      final name = SvgManifest.fileName(page, extension);
      if (!await File('$folder/$name$_packed').exists()) return false;
    }
    return true;
  }

  /// Makes sure the two files of [page] are on the device, without decoding
  /// them. Concurrent calls for one page share one download; once it ends,
  /// in success or failure, the next call starts afresh.
  Future<void> fetch(int page) =>
      _inFlight[page] ??= _ensure(page).whenComplete(() {
        _inFlight.remove(page);
      });

  Future<void> _ensure(int page) async {
    final manifest = await _manifest();
    final entry = manifest.entry(page);
    final folder = await _folder();
    File packedOf(String extension) =>
        File('$folder/${SvgManifest.fileName(page, extension)}$_packed');
    Future<List<String>> missing() async => [
      for (final extension in _extensions)
        if (!await packedOf(extension).exists()) extension,
    ];
    var needed = await missing();
    if (needed.isEmpty) return;
    // The whole Mushaf may be on the device still in its archives: the
    // system finished the download while the app was closed, or the
    // unpacking was cut short. It is unpacked first, so a page that came
    // with it never goes to the network.
    if (await hasArchives()) {
      await install();
      needed = await missing();
    }
    // The page's two files come down together, then are checked and packed
    // in one go, off the main isolate when they are large, so a page arriving
    // while the reader turns pages does not stall a frame.
    final uris = [
      for (final extension in needed) manifest.url(page, extension),
    ];
    final expected = [
      for (final extension in needed)
        extension == 'svg' ? entry.svgSha256 : entry.jsonSha256,
    ];
    // A local, so the closure below (sent to an isolate) never holds the
    // store.
    final limit = _downloadLimit;
    final fetched = await Future.wait(uris.map(_fetch)).timeout(
      limit,
      onTimeout: () => throw PageDownloadException(
        uris.first,
        'took longer than $limit',
        unreachable: true,
      ),
    );
    List<List<int>?> pack() => [
      for (var i = 0; i < fetched.length; i++)
        _checkAndPack(fetched[i], expected[i]),
    ];
    // A small file costs less than starting an isolate for it.
    final size = fetched.fold<int>(0, (sum, bytes) => sum + bytes.length);
    final packed = size < _offMainBytes ? pack() : await Isolate.run(pack);
    for (var i = 0; i < needed.length; i++) {
      final compressed = packed[i];
      if (compressed == null) {
        throw PageDownloadException(uris[i], 'checksum mismatch');
      }
      await _writeFile(packedOf(needed[i]), compressed);
    }
  }

  /// From this many downloaded bytes, a page is checked and packed in an
  /// isolate of its own.
  static const int _offMainBytes = 64 * 1024;

  /// [bytes] gzip-compressed when their SHA-256 is [expected]; else null.
  static List<int>? _checkAndPack(List<int> bytes, String expected) =>
      sha256.convert(bytes).toString() == expected ? gzip.encode(bytes) : null;

  /// The page nearest [page], either way, whose files are on the device;
  /// null when none is. [page] itself is not counted.
  Future<int?> nearestOnDevice(int page) async {
    if (await filesOnDevice() == 0) return null;
    final count = (await _manifest()).pageCount;
    for (var step = 1; step < count; step++) {
      for (final candidate in [page - step, page + step]) {
        if (candidate < 1 || candidate > count) continue;
        if (await isOnDevice(candidate)) return candidate;
      }
    }
    return null;
  }

  /// Whether every page file of the Mushaf is on the device.
  Future<bool> complete() async =>
      await filesOnDevice() >= await packFileCount();

  /// The page nearest [page], going on through the Mushaf and then from its
  /// start, whose files are not all on the device; null when every page is.
  Future<int?> nearestMissing(int page) async {
    final count = (await _manifest()).pageCount;
    if (await complete()) return null;
    final start = page.clamp(1, count);
    for (var step = 0; step < count; step++) {
      final candidate = (start - 1 + step) % count + 1;
      if (!await isOnDevice(candidate)) return candidate;
    }
    return null;
  }

  /// Folder, under [directory], the pack's archives are downloaded into.
  Future<String> _archiveFolder() async => '${await _folder()}/$_archives';

  /// How many page files a complete pack holds.
  Future<int> packFileCount() async =>
      (await _manifest()).pageCount * _extensions.length;

  /// How many page files are on the device.
  Future<int> filesOnDevice() async {
    final names = await _names(await _folder());
    return names.where((name) => name.endsWith(_packed)).length;
  }

  /// The parts of the archives still to download for the offline pack, as
  /// the system downloader should fetch them: only the runs of page files
  /// neither on the device nor already downloaded and waiting. Empty when
  /// every page is on the device. The first time, each archive's file list
  /// is read from its end (one small download) and kept, or taken from the
  /// app without a connection. An archive whose host will not send parts, or
  /// cannot be reached and has no bundled list, is asked for whole. So this
  /// never needs the internet; with [askServer] false, the server being known
  /// not to answer, the app's list is taken without waiting for it.
  Future<List<PackFile>> missing({bool askServer = true}) async {
    if (await filesOnDevice() >= await packFileCount()) return const [];
    final manifest = await _manifest();
    final folder = await _folder();
    final onDevice = await _names(folder);
    final waiting = await _names(await _archiveFolder());
    final files = <PackFile>[];
    for (final archive in manifest.archives) {
      // A whole archive from an earlier version waits to be installed.
      if (waiting.contains(archive.name)) continue;
      final List<ZipEntry> entries;
      try {
        entries = await _entriesOf(archive, askServer: askServer);
      } on Object catch (error) {
        if (error is! PageDownloadException && !isUnreachable(error)) rethrow;
        // No part can be asked for: the archive comes whole, as before
        // parts, and is installed once it has all arrived.
        files.add((
          url: archive.url,
          path: 'svg/${manifest.edition}/$_archives/${archive.name}',
          bytes: archive.bytes,
          range: null,
        ));
        continue;
      }
      final arrived = [
        for (final name in waiting)
          if (_partOf(name) case (archive: final of, :final start, :final end)
              when of == archive.name)
            (start: start, end: end),
      ];
      bool wanted(ZipEntry entry) {
        final file = _pageFileOf(entry.name, manifest.pageCount);
        if (file == null) return false;
        if (onDevice.contains(
          '${SvgManifest.fileName(file.page, file.extension)}$_packed',
        )) {
          return false;
        }
        return !arrived.any(
          (part) => entry.start >= part.start && entry.end - 1 <= part.end,
        );
      }

      for (final range in ZipRanges.ranges(entries, wanted)) {
        files.add((
          url: archive.url,
          path:
              'svg/${manifest.edition}/$_archives/'
              '${archive.name}$_partMark${range.start}-${range.end}',
          bytes: range.end - range.start + 1,
          range: (start: range.start, end: range.end),
        ));
      }
    }
    return files;
  }

  /// How many bytes the download at [path] is, a path [missing] gave: the
  /// part's range, or the whole archive's size; 0 for a path it never gives.
  Future<int> bytesOf(String path) async {
    final name = path.substring(path.lastIndexOf('/') + 1);
    if (_partOf(name) case (:final start, :final end, archive: _)) {
      return end - start + 1;
    }
    for (final archive in (await _manifest()).archives) {
      if (archive.name == name) return archive.bytes;
    }
    return 0;
  }

  /// The file list of [archive]: kept on the device once read from the
  /// archive's end, or, when that cannot be reached, from the app.
  Future<List<ZipEntry>> _entriesOf(
    SvgArchive archive, {
    required bool askServer,
  }) async {
    final kept = File(await _indexOf(archive.sha256));
    if (await kept.exists()) {
      try {
        final entries = ZipRanges.decode(await kept.readAsString());
        if (entries.isNotEmpty) return entries;
      } on FormatException {
        // Read again below.
      }
    }
    var entries = askServer ? null : await _bundled(archive);
    if (entries == null) {
      final start = archive.bytes > ZipRanges.tailBytes
          ? archive.bytes - ZipRanges.tailBytes
          : 0;
      try {
        final asked = _fetchRange(archive.url, start, archive.bytes - 1);
        final tail = await (_index == null ? asked : asked.timeout(_listWait));
        entries = ZipRanges.entries(tail, archive.bytes);
      } on Object catch (error) {
        if (!isUnreachable(error)) rethrow;
        entries = await _bundled(archive);
        if (entries == null) rethrow;
      }
    }
    await kept.parent.create(recursive: true);
    await kept.writeAsString(ZipRanges.encode(entries), flush: true);
    return entries;
  }

  Future<String> _indexOf(String sha) async =>
      '${await _folder()}/$_indexes/$sha.json';

  /// The bundled file list of [archive]; null when the app holds none for
  /// those bytes (an archive another host serves).
  Future<List<ZipEntry>?> _bundled(SvgArchive archive) async {
    final read = _index;
    if (read == null) return null;
    final lists = jsonDecode(await read()) as Map<String, dynamic>;
    final rows = lists[archive.sha256];
    if (rows is! List<dynamic>) return null;
    final entries = ZipRanges.fromRows(rows);
    return entries.isEmpty ? null : entries;
  }

  Future<File> _asked() async => File('${await _folder()}/wanted.json');

  /// Keeps that the whole reading was asked for, with the words of its
  /// download's notification ([text]), until it is stopped or every page is
  /// on the device (null). The system can drop a download it holds (iOS does
  /// when the app is swiped away); this is what it is asked again from.
  ///
  /// Returns the name given to this request (see [wantedRequest]); empty
  /// when the request is forgotten.
  Future<String> setWanted(PackNotificationText? text) async {
    final file = await _asked();
    if (text == null) {
      try {
        await file.delete();
      } on PathNotFoundException {
        // Never asked for, or forgotten already by another part of the app.
      }
      return '';
    }
    final request =
        '${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(1 << 32)}';
    await file.parent.create(recursive: true);
    await file.writeAsString(
      jsonEncode({...text.toJson(), _requestKey: request}),
      flush: true,
    );
    return request;
  }

  static const String _requestKey = 'request';

  /// The name of the request the download was last asked for with, which its
  /// parts carry, so a part's end is told from one of an earlier request.
  /// Null when no reading is asked for; empty for one kept without a name.
  Future<String?> wantedRequest() async {
    final file = await _asked();
    try {
      final kept = jsonDecode(await file.readAsString());
      return kept is Map && kept[_requestKey] is String
          ? kept[_requestKey] as String
          : '';
    } on PathNotFoundException {
      return null;
    } on FormatException {
      return '';
    }
  }

  /// The notification's words of a download asked for and not stopped; null
  /// when none was.
  Future<PackNotificationText?> wanted() async {
    final file = await _asked();
    if (!await file.exists()) return null;
    try {
      return PackNotificationText.fromJson(
        jsonDecode(await file.readAsString()),
      );
    } on FormatException {
      return null;
    }
  }

  /// The archive, start and end of the part named [name]; null for a whole
  /// archive.
  static ({String archive, int start, int end})? _partOf(String name) {
    final mark = name.lastIndexOf(_partMark);
    if (mark < 0) return null;
    final bounds = name.substring(mark + 1).split('-');
    if (bounds.length != 2) return null;
    final start = int.tryParse(bounds[0]);
    final end = int.tryParse(bounds[1]);
    if (start == null || end == null) return null;
    return (archive: name.substring(0, mark), start: start, end: end);
  }

  /// The page and kind of the archive file named [name], when it is one of
  /// the [pageCount] pages' files.
  static ({int page, String extension})? _pageFileOf(
    String name,
    int pageCount,
  ) {
    final match = _pageFile.firstMatch(name);
    if (match == null) return null;
    final page = int.parse(match.group(1)!);
    if (page < 1 || page > pageCount) return null;
    return (page: page, extension: match.group(2)!);
  }

  /// Whether a downloaded archive waits to be installed.
  Future<bool> hasArchives() async =>
      (await _names(await _archiveFolder())).isNotEmpty;

  /// Installs every downloaded part of an archive (and any whole archive an
  /// earlier version downloaded): takes out each page file, checks it
  /// against the manifest, and keeps it compressed. The part is deleted
  /// afterwards, sound or not; a page that fails its checksum is fetched
  /// again with the next download.
  ///
  /// Safe to interrupt: pages already installed are skipped the next time.
  /// Calls made while one is running share it, so one store never takes an
  /// archive apart twice at once. The system downloader's own unpacking
  /// (`unpackArrivedPart`) may run beside it: each page is written whole or
  /// not at all, and a file the other took first is passed over. With
  /// [keepUnlisted], a part that cannot be read with this manifest is left
  /// for a store that can (another host's archives).
  Future<void> install({bool keepUnlisted = false}) =>
      _installing ??= _install(keepUnlisted: keepUnlisted)
          .whenComplete(() => _installing = null);

  Future<void>? _installing;

  Future<void> _install({required bool keepUnlisted}) async {
    final manifest = await _manifest();
    final folder = await _folder();
    final archives = await _archiveFolder();
    final names = await _names(archives);
    if (names.isEmpty) return;
    final indexes = '$folder/$_indexes';
    await Isolate.run(() async {
      for (final name in names) {
        final file = File('$archives/$name');
        final part = _partOf(name);
        SvgArchive? known;
        for (final archive in manifest.archives) {
          if (archive.name == (part?.archive ?? name)) known = archive;
        }
        if (keepUnlisted &&
            (known == null ||
                part != null &&
                    !await File('$indexes/${known.sha256}.json').exists())) {
          continue;
        }
        try {
          if (part != null) {
            if (known != null) {
              await _unpackPart(
                file,
                part.start,
                '$indexes/${known.sha256}.json',
                folder,
                manifest,
              );
            }
          } else if (known != null &&
              (await sha256.bind(file.openRead()).first).toString() ==
                  known.sha256) {
            await _unpack(file, folder, manifest);
          }
        } on FileSystemException {
          // The archive went while it was read: the system downloader moved
          // or removed it, or another unpacking took it first. What was
          // unpacked stays; the rest is downloaded again.
        }
        try {
          await file.delete();
        } on PathNotFoundException {
          // Taken by another unpacking.
        }
      }
    });
  }

  static final RegExp _pageFile = RegExp(r'(?:^|/)(\d{3})\.(svg|json)$');

  /// Takes the page files out of [part], the bytes of an archive from
  /// [start] on, by the archive's file list kept at [index], keeping those
  /// that match the manifest.
  static Future<void> _unpackPart(
    File part,
    int start,
    String index,
    String folder,
    SvgManifest manifest,
  ) async {
    final listed = File(index);
    if (!await listed.exists()) return;
    final entries = ZipRanges.decode(await listed.readAsString());
    final bytes = await part.readAsBytes();
    final end = start + bytes.length;
    for (final entry in entries) {
      if (entry.start < start || entry.end > end) continue;
      final file = _pageFileOf(entry.name, manifest.pageCount);
      if (file == null) continue;
      final packed = File(
        '$folder/${SvgManifest.fileName(file.page, file.extension)}$_packed',
      );
      if (await packed.exists()) continue;
      final List<int>? content;
      try {
        content = ZipRanges.read(bytes, start, entry);
      } on FormatException {
        continue;
      }
      final expected = file.extension == 'svg'
          ? manifest.entry(file.page).svgSha256
          : manifest.entry(file.page).jsonSha256;
      if (content != null && sha256.convert(content).toString() == expected) {
        await _writePacked(packed, content);
      }
    }
  }

  /// Takes the page files out of [archive], one at a time so memory stays
  /// small, keeping those that match the manifest.
  static Future<void> _unpack(
    File archive,
    String folder,
    SvgManifest manifest,
  ) async {
    final input = InputFileStream(archive.path);
    final entries = ZipDecoder().decodeStream(input);
    try {
      for (final entry in entries.files) {
        final match = _pageFile.firstMatch(entry.name);
        if (!entry.isFile || match == null) continue;
        final page = int.parse(match.group(1)!);
        final extension = match.group(2)!;
        if (page < 1 || page > manifest.pageCount) continue;
        final packed = File(
          '$folder/${SvgManifest.fileName(page, extension)}$_packed',
        );
        if (await packed.exists()) continue;
        final bytes = entry.readBytes();
        final expected = extension == 'svg'
            ? manifest.entry(page).svgSha256
            : manifest.entry(page).jsonSha256;
        if (bytes != null && sha256.convert(bytes).toString() == expected) {
          await _writePacked(packed, bytes);
        }
        entry.closeSync();
      }
    } finally {
      await entries.clear();
      await input.close();
    }
  }

  /// How many bytes the pages take on the device.
  Future<int> bytesOnDevice() async {
    final folder = Directory(await _folder());
    if (!await folder.exists()) return 0;
    var total = 0;
    await for (final entity in folder.list()) {
      if (entity is! File) continue;
      // A side file may be renamed or removed between the listing and here
      // (a page arriving): `stat` says so instead of throwing.
      final stat = await entity.stat();
      if (stat.type != FileSystemEntityType.notFound) total += stat.size;
    }
    return total;
  }

  /// Deletes every page on the device.
  Future<void> deleteAll() async {
    final folder = Directory(await _folder());
    if (await folder.exists()) await folder.delete(recursive: true);
  }

  static Future<Set<String>> _names(String folder) async {
    final directory = Directory(folder);
    if (!await directory.exists()) return const {};
    return {
      await for (final entity in directory.list())
        if (entity is File) entity.uri.pathSegments.last,
    };
  }

  static Future<void> _delete(String folder, int page) async {
    for (final extension in _extensions) {
      final file = File(
        '$folder/${SvgManifest.fileName(page, extension)}$_packed',
      );
      try {
        await file.delete();
      } on PathNotFoundException {
        // Not there, or another call removed it first.
      }
    }
  }

  /// Written to a side file first, so a half-written file is never read.
  static Future<void> _writePacked(File packed, List<int> bytes) =>
      _writeFile(packed, gzip.encode(bytes));

  /// Writes [compressed] to [packed] by way of a side file.
  static Future<void> _writeFile(File packed, List<int> compressed) async {
    await packed.parent.create(recursive: true);
    // Each write has its own side file (the unpacking runs in an isolate of
    // its own), so two writes of one file never mix.
    final temp = File(
      '${packed.path}.${DateTime.now().microsecondsSinceEpoch}-'
      '${_random.nextInt(1 << 32)}.part',
    );
    await temp.writeAsBytes(compressed, flush: true);
    await temp.rename(packed.path);
  }

  static final Random _random = Random();

  /// Runs [work] when a place is free: at most [_preparing] pages are
  /// prepared at once, so they do not fight over the processor. The page
  /// asked for last goes first; it is the one the reader has just turned to.
  Future<T> _inTurn<T>(Future<T> Function() work) async {
    if (_busy >= _preparing) {
      final turn = Completer<void>();
      _waiting.add(turn);
      // Whoever finishes hands its place straight over.
      await turn.future;
    } else {
      _busy++;
    }
    try {
      return await work();
    } finally {
      if (_waiting.isEmpty) {
        _busy--;
      } else {
        _waiting.removeLast().complete();
      }
    }
  }

  /// Reads, re-checks, parses and compiles a page; null when a file is
  /// damaged.
  static Future<SvgPagePicture?> _decode(
    String folder,
    int page,
    SvgPageEntry entry,
    double stretch, {
    required bool ordered,
  }) async {
    Future<String?> read(String extension, String expected) async {
      final file = File(
        '$folder/${SvgManifest.fileName(page, extension)}$_packed',
      );
      try {
        final bytes = gzip.decode(await file.readAsBytes());
        if (sha256.convert(bytes).toString() != expected) return null;
        return utf8.decode(bytes);
      } on Exception {
        return null;
      }
    }

    final svg = await read('svg', entry.svgSha256);
    final json = await read('json', entry.jsonSha256);
    if (svg == null || json == null) return null;
    try {
      return SvgPageCompiler.compile(
        SvgPageParser.page(page, svg: svg, json: json, ordered: ordered),
        stretch: stretch,
      );
    } on FormatException {
      return null;
    }
  }

  /// One client for every page, so its connections are kept and reused: a new
  /// client for each file paid a new secure handshake each time.
  static final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 8)
    ..idleTimeout = const Duration(seconds: 20);

  /// Downloads the bytes [start] to [end] (inclusive) of [uri], as
  /// [download] does the whole file.
  static Future<Uint8List> downloadRange(Uri uri, int start, int end) =>
      download(uri, range: (start: start, end: end));

  /// Downloads [uri] with the shared client (or [client]); only the bytes of
  /// [range] when it is given, which the server must answer as a part.
  ///
  /// Every wait has an end: for the answer to begin ([answer]), between two
  /// parts of the body ([idle]), and for the whole file ([whole]). A
  /// download that stalls is cut off and fails as unreachable, so a page
  /// never waits on it for ever. An answer that is not the file is read off
  /// (or cut off when it stalls too) before it is reported.
  @visibleForTesting
  static Future<Uint8List> download(
    Uri uri, {
    HttpClient? client,
    ({int start, int end})? range,
    Duration answer = const Duration(seconds: 30),
    Duration idle = const Duration(seconds: 20),
    Duration whole = const Duration(minutes: 2),
  }) async {
    HttpClientRequest? request;
    final clock = Stopwatch()..start();
    try {
      request = await (client ?? _client).getUrl(uri).timeout(answer);
      if (range != null) {
        request.headers.set(
          HttpHeaders.rangeHeader,
          'bytes=${range.start}-${range.end}',
        );
      }
      final response = await request.close().timeout(answer);
      final wanted = range == null ? HttpStatus.ok : HttpStatus.partialContent;
      if (response.statusCode != wanted) {
        // Read off, so the connection can be used again.
        try {
          await response.drain<void>().timeout(idle);
        } on Object {
          request.abort();
        }
        throw PageDownloadException(uri, 'HTTP ${response.statusCode}');
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in response.timeout(idle)) {
        builder.add(chunk);
        if (clock.elapsed > whole) {
          throw TimeoutException('Download took longer than $whole', whole);
        }
      }
      return builder.takeBytes();
    } on PageDownloadException {
      rethrow;
    } on Exception catch (error) {
      // Nothing more is waited for: the connection is let go.
      request?.abort(error);
      if (!isUnreachable(error)) rethrow;
      throw PageDownloadException(
        uri,
        '${error.runtimeType}',
        unreachable: true,
      );
    }
  }
}
