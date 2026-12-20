import 'package:meta/meta.dart';
import 'package:mre_quran/core/assets/app_assets.dart';

/// How an edition's pages are drawn.
enum MushafPageKind {
  /// Vector pages from quran-ws/quran-svg: an SVG of the page and a JSON
  /// list of where each ayah lies. See `docs/QURAN_SOURCES.md`, section 14.
  svg,
}

/// A reading's own text, bundled with the app: copied and shared from its
/// pages. See `docs/QURAN_SOURCES.md`, section 15.
@immutable
class EditionText {
  /// Describes the text in [asset], drawn in [fontFamily].
  const EditionText({
    required this.asset,
    required this.sha256,
    required this.fontFamily,
    this.unmatchedSurahs = const {},
    this.hafsMap,
    this.hafsMapSha256,
  });

  /// The bundled text file.
  final String asset;

  /// SHA-256 of the file's bytes, checked before it is used.
  final String sha256;

  /// The King Fahd Complex font of the reading.
  final String fontFamily;

  /// Surahs whose ayahs the text and the printed pages count differently.
  /// Their ayahs give no text, so none is ever tied to the wrong words.
  final Set<int> unmatchedSurahs;

  /// Which Hafs ayah(s) each ayah is, where its number does not say
  /// (`surah|ayah|hafs,hafs` lines from `tool/build_riwaya_tafsir_map.py`),
  /// so its tafsir is the right one. Null for a reading that counts as Hafs.
  final String? hafsMap;

  /// SHA-256 of [hafsMap], checked before it is used.
  final String? hafsMapSha256;
}

/// One printed Mushaf the reader can show.
///
/// Every edition is a single entry in [MushafEditions.all]. Adding one takes
/// that entry and its manifest; nothing else in the app changes. How:
/// `docs/QURAN_SOURCES.md`, section 14, "Adding a Mushaf".
@immutable
class MushafEdition {
  /// Creates an edition.
  const MushafEdition({
    required this.id,
    required this.names,
    required this.manifestSha256,
    this.kind = MushafPageKind.svg,
    this.matchesAppText = false,
    this.linesInDrawingOrder = true,
    this.downloadGroupName,
    this.text,
  });

  /// The reading's own text, when the edition is not the app's text and
  /// its text is bundled.
  final EditionText? text;

  /// The edition's name in its source, its folder on the device, and the
  /// value saved in the settings. Never change it once released.
  final String id;

  /// What readers call it, by language code. A language without a name
  /// falls back to Arabic. These are the edition's own titles, like a
  /// surah's name, so they live with it and not in the app's strings.
  final Map<String, String> names;

  /// How its pages are drawn.
  final MushafPageKind kind;

  /// SHA-256 of its manifest's content, compactly re-encoded
  /// (`jsonEncode(jsonDecode(file))`), checked by a test.
  final String manifestSha256;

  /// Whether the app's own text matches these pages word for word and ayah
  /// for ayah. Only then may a page's ayah be copied, explained, bookmarked
  /// or highlighted from the app's text, and the text stand in for a page.
  final bool matchesAppText;

  /// Whether its files draw the script line by line, so the drawing order
  /// tells the lines apart (`tool/check_svg_lines.dart` reports it). When
  /// it does not, each outline is placed on a line by where it lies, which
  /// is wrong for about three outlines in ten thousand. Every edition's
  /// lines are spread to fill a tall screen either way.
  final bool linesInDrawingOrder;

  /// Name of its offline download, when it is not the usual one.
  final String? downloadGroupName;

  /// Name of its offline download with the system downloader.
  String get downloadGroup => downloadGroupName ?? 'mushaf-svg-$id';

  /// Bundled asset holding its manifest.
  String get manifestAsset => AppAssets.svgManifest(id);

  /// Bundled asset listing the files inside its archives.
  String get indexAsset => AppAssets.svgIndex(id);

  /// Its name in [languageCode], or in Arabic.
  String name(String languageCode) => names[languageCode] ?? names['ar']!;

  @override
  bool operator ==(Object other) => other is MushafEdition && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => id;
}

/// Every printed Mushaf the app offers, in the order it lists them.
abstract final class MushafEditions {
  /// Hafs from Asim: the reading of the app's text, search and tafsir.
  static const hafs = MushafEdition(
    id: 'hafs-kfqc',
    names: {'ar': 'حفص عن عاصم', 'en': 'Hafs from Asim'},
    manifestSha256:
        'd78c3b6779fbdd18fac9502c39877fed089fd1dcf2e1b0f0458d9da228864bcd',
    matchesAppText: true,
    // The name it had when it was the only edition, so a download begun
    // then is still found.
    downloadGroupName: 'mushaf-svg',
  );

  /// Shu'bah from Asim.
  static const shubah = MushafEdition(
    id: 'shubah-kfqc',
    // Its outlines are drawn grouped by shape, not line by line.
    linesInDrawingOrder: false,
    names: {'ar': 'شعبة عن عاصم', 'en': "Shu'bah from Asim"},
    text: EditionText(
      asset: AppAssets.shubahText,
      sha256:
          'f7096ac52f59f063cb8e0dd84ac366e39df54893e06a991f3e6a1f428e33fc81',
      fontFamily: 'KfgqpcShubah',
    ),
    manifestSha256:
        '92061306f29f99cd303d3b802934aaa976de61622dc734f616fda4a7f9635f20',
  );

  /// Warsh from Nafi'.
  static const warsh = MushafEdition(
    id: 'warsh-kfqc',
    names: {'ar': 'ورش عن نافع', 'en': "Warsh from Nafi'"},
    text: EditionText(
      asset: AppAssets.warshText,
      hafsMap: 'assets/quran/riwayat/warsh_hafs.txt',
      hafsMapSha256:
          '75976296adf358e8171bbc7aeb4909b2a66f50cd4c2178ac58fd08fa96de33ea',
      sha256:
          '67a4c805228fcd8eb0388ffd48b414685e5c5c8ef995e12c421c72057955bb0f',
      fontFamily: 'KfgqpcWarsh',
    ),
    manifestSha256:
        'c41fc869c27fb8a088dca2d343fd24f5f58fb2b794130bd0472a4a742f45cd9c',
  );

  /// Qalun from Nafi'.
  static const qalon = MushafEdition(
    id: 'qalon-kfqc',
    // Its outlines are drawn grouped by shape, not line by line.
    linesInDrawingOrder: false,
    names: {'ar': 'قالون عن نافع', 'en': "Qalun from Nafi'"},
    text: EditionText(
      asset: AppAssets.qalonText,
      hafsMap: 'assets/quran/riwayat/qalon_hafs.txt',
      hafsMapSha256:
          '75976296adf358e8171bbc7aeb4909b2a66f50cd4c2178ac58fd08fa96de33ea',
      sha256:
          'd3096be3b415eb0b980fd290cd743040ef19e6d4eb7f7c2ee84e5966442e5cd3',
      fontFamily: 'KfgqpcQalon',
    ),
    manifestSha256:
        'dd942b855a2f8ea5a6151f669a00c62356cf14441c2dab8c080cf3ea3935e05d',
  );

  /// Al-Duri from Abu Amr.
  static const douri = MushafEdition(
    id: 'douri-kfqc',
    // Its outlines are drawn grouped by shape, not line by line.
    linesInDrawingOrder: false,
    names: {'ar': 'الدوري عن أبي عمرو', 'en': 'Al-Duri from Abu Amr'},
    text: EditionText(
      asset: AppAssets.douriText,
      hafsMap: 'assets/quran/riwayat/douri_hafs.txt',
      hafsMapSha256:
          'edab3a6bf280b9347580353480ea931e2edb99ac263abade53996716ea812997',
      sha256:
          '1bd4ed42efa964b3fd58251e37e93372050cb5a4d847dec33bba7c4185313f24',
      fontFamily: 'KfgqpcDouri',
      // Al-Mulk: 30 ayahs in the text, 31 on the pages (a known difference
      // in counting; see the quran-svg repository's qiraat_map notes).
      unmatchedSurahs: {67},
    ),
    manifestSha256:
        '6ba8c13e0b9350919262906d1ed08efe902e002d83207b601b801839ef081a8e',
  );

  /// All of them. The first is the default.
  static const List<MushafEdition> all = [hafs, shubah, warsh, qalon, douri];

  /// The edition saved as [id], or null when there is none such.
  static MushafEdition? byId(String? id) {
    for (final edition in all) {
      if (edition.id == id) return edition;
    }
    return null;
  }
}
