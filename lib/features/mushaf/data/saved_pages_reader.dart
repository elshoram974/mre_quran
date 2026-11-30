import 'dart:io';
import 'dart:isolate';

import '../domain/saved_pages.dart';
import '../domain/svg_manifest.dart';
import 'svg_page_store.dart';

/// Reads which pages of a reading are on the device, straight from the page
/// store's folder, in one listing.
///
/// It follows the store's layout: a reading's pages are kept in
/// `<store directory>/svg/<edition>/`, each page as `NNN.svg.gz` and
/// `NNN.json.gz` (see [SvgPageStore]). Files still being written (`.part`)
/// and the offline pack's archives (in `pack/`) are not pages.
abstract final class SavedPagesReader {
  static final RegExp _pageFile = RegExp(r'^(\d{3,})\.(svg|json)\.gz$');

  /// The pages of [manifest]'s reading that [store] holds, and the bytes
  /// their files take. The folder is read off the main isolate.
  static Future<SavedPages> read(
    SvgPageStore store,
    SvgManifest manifest,
  ) async {
    final folder = await _folder(store, manifest);
    final count = manifest.pageCount;
    final found = await Isolate.run(() => _scan(folder, count));
    return SavedPages(pageCount: count, pages: found.pages, bytes: found.bytes);
  }

  /// The bytes [page]'s two files take, or null unless both are there.
  static Future<int?> bytesOf(
    SvgPageStore store,
    SvgManifest manifest,
    int page,
  ) async {
    final folder = await _folder(store, manifest);
    var total = 0;
    for (final extension in const ['svg', 'json']) {
      final stat = await FileStat.stat(
        '$folder/${SvgManifest.fileName(page, extension)}.gz',
      );
      if (stat.type != FileSystemEntityType.file) return null;
      total += stat.size;
    }
    return total;
  }

  static Future<String> _folder(
    SvgPageStore store,
    SvgManifest manifest,
  ) async => '${(await store.directory()).path}/svg/${manifest.edition}';

  static ({List<int> pages, int bytes}) _scan(String folder, int count) {
    final directory = Directory(folder);
    if (!directory.existsSync()) return (pages: const [], bytes: 0);
    final svg = List<bool>.filled(count + 1, false);
    final json = List<bool>.filled(count + 1, false);
    var bytes = 0;
    for (final entity in directory.listSync(followLinks: false)) {
      if (entity is! File) continue;
      final match = _pageFile.firstMatch(entity.uri.pathSegments.last);
      if (match == null) continue;
      bytes += entity.statSync().size;
      final page = int.parse(match.group(1)!);
      if (page < 1 || page > count) continue;
      (match.group(2) == 'svg' ? svg : json)[page] = true;
    }
    return (
      pages: [
        for (var page = 1; page <= count; page++)
          if (svg[page] && json[page]) page,
      ],
      bytes: bytes,
    );
  }
}
