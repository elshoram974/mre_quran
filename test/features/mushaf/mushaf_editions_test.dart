import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/data/svg_manifest_parser.dart';
import 'package:mre_quran/features/mushaf/data/zip_ranges.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';

void main() {
  test('every edition has its own id, download and manifest', () {
    final ids = {for (final e in MushafEditions.all) e.id};
    final groups = {for (final e in MushafEditions.all) e.downloadGroup};
    expect(ids, hasLength(MushafEditions.all.length));
    expect(groups, hasLength(MushafEditions.all.length));
    for (final edition in MushafEditions.all) {
      expect(
        File(edition.manifestAsset).existsSync(),
        isTrue,
        reason: '$edition',
      );
      expect(edition.manifestSha256, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(edition.names['ar'], isNotEmpty);
    }
  });

  test('every manifest and file list is bundled', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/quran/svg/\n'));
    for (final edition in MushafEditions.all) {
      // The folder is bundled as a whole: what is in it ships.
      for (final asset in [edition.manifestAsset, edition.indexAsset]) {
        expect(asset, startsWith('assets/quran/svg/'), reason: '$edition');
        expect(File(asset).existsSync(), isTrue, reason: asset);
      }
    }
  });

  test('Hafs is the default and the only one tied to the app text', () {
    expect(MushafEditions.all.first, MushafEditions.hafs);
    expect(
      [
        for (final e in MushafEditions.all)
          if (e.matchesAppText) e,
      ],
      [MushafEditions.hafs],
    );
    // A download begun before there were several editions is still found.
    expect(MushafEditions.hafs.downloadGroup, 'mushaf-svg');
  });

  test('each bundled list matches its archives and holds every page', () {
    // Of each list's content, compactly re-encoded, as the manifests' are.
    const recorded = {
      'hafs-kfqc':
          'ee1010dead4f56d9fe602f5371902f17dbf23c2e2e9faf8a184e89178d5e214b',
      'shubah-kfqc':
          'a041aace9ea8f167eb873cfb17fbb890138d5316ed371ad51b8cc2796c607159',
      'warsh-kfqc':
          '85adc2b6a05e19209e18e36a2f246023a2b5b50bddffbd29079905d0d88e9679',
      'qalon-kfqc':
          'b632ebe80ec1fed90aef6085a988739e4392d35d22e6da0c2099b75744e0b3cd',
      'douri-kfqc':
          '19f85542cb3261d4ace55a198449da332ca4cb70ccfb67f809362f4db15e9b73',
    };
    for (final edition in MushafEditions.all) {
      final manifest = SvgManifestParser.parse(
        File(edition.manifestAsset).readAsStringSync(),
      );
      final lists = jsonDecode(
        File(edition.indexAsset).readAsStringSync(),
      ) as Map<String, dynamic>;
      expect(
        sha256.convert(utf8.encode(jsonEncode(lists))).toString(),
        recorded[edition.id],
        reason: '$edition',
      );
      expect(lists, hasLength(manifest.archives.length), reason: '$edition');
      for (final archive in manifest.archives) {
        final entries = ZipRanges.fromRows(
          lists[archive.sha256] as List<dynamic>,
        );
        final extension = archive.name.split('-').last.split('.').first;
        final pages = {
          for (final entry in entries)
            if (RegExp('(^|/)\\d{3}\\.$extension\$').hasMatch(entry.name))
              entry.name.split('/').last,
        };
        expect(pages, hasLength(604), reason: archive.name);
        // Each file ends where the next begins, inside the archive.
        for (var i = 1; i < entries.length; i++) {
          expect(entries[i - 1].end, entries[i].start, reason: archive.name);
        }
        expect(entries.last.end, lessThan(archive.bytes), reason: archive.name);
      }
    }
  });

  test('a name falls back to Arabic, and an unknown id finds nothing', () {
    expect(MushafEditions.warsh.name('fr'), 'ورش عن نافع');
    expect(MushafEditions.warsh.name('en'), "Warsh from Nafi'");
    expect(MushafEditions.byId('warsh-kfqc'), MushafEditions.warsh);
    expect(MushafEditions.byId('nope'), isNull);
  });
}
