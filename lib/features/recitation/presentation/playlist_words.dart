import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/recitation_providers.dart';
import '../data/reciters_catalogue.dart';
import '../domain/last_played.dart';
import '../domain/playlist.dart';
import '../domain/reciter.dart';

/// The words that describe a playlist and its entries, in the app's language
/// and digits.
class PlaylistWords {
  /// Creates the words from the pieces they need.
  const PlaylistWords({
    required this.l10n,
    required this.language,
    required this.digits,
    required this.metadata,
    required this.currentReciter,
  });

  /// Reads the pieces from [context] and [ref], and rebuilds with them.
  factory PlaylistWords.watch(BuildContext context, WidgetRef ref) =>
      PlaylistWords(
        l10n: context.l10n,
        language: Localizations.localeOf(context).languageCode,
        digits: ref.watch(digitsFormatterProvider),
        metadata: ref.watch(quranMetadataProvider).value,
        currentReciter: ref.watch(currentReciterProvider),
      );

  /// The app's strings.
  final AppLocalizations l10n;

  /// The language code of the app.
  final String language;

  /// Writes a number in the digits the person chose.
  final String Function(int) digits;

  /// The surah list, or null while it loads.
  final QuranMetadata? metadata;

  /// The reciter that plays when a passage has none of its own.
  final Reciter currentReciter;

  /// The name of surah [number].
  String surah(int number) =>
      metadata?.surahs[number - 1].nameIn(language) ?? digits(number);

  /// «البقرة»: a whole surah; «البقرة ٢٥٥»: one ayah; «البقرة ٢٥٥–٢٥٧»: a run
  /// in one surah; «البقرة ٢٥٥ ← آل عمران ٣»: a run across surahs.
  String range(PlaylistEntry entry) {
    final from = entry.from;
    final to = entry.to;
    final count = metadata?.surahs[from.surah - 1].ayahCount;
    if (count != null && entry.coversWholeSurah(count)) {
      return surah(from.surah);
    }
    if (entry.isSingleAyah) {
      return l10n.playlistRangeOne(surah(from.surah), digits(from.ayah));
    }
    if (entry.isSingleSurah) {
      return l10n.playlistRangeSame(
        surah(from.surah),
        digits(from.ayah),
        digits(to.ayah),
      );
    }
    return l10n.playlistRangeCross(
      surah(from.surah),
      digits(from.ayah),
      surah(to.surah),
      digits(to.ayah),
    );
  }

  /// «الكهف · آية ٥»: where a playlist was left.
  String place(LastPlayed place) => place.ayah < 1
      ? surah(place.surah)
      : l10n.listenPlace(surah(place.surah), digits(place.ayah));

  /// Who recites [entry], by name: an entry with no reciter of its own is
  /// heard in the current one.
  String reciter(PlaylistEntry entry) {
    final own = entry.reciterId == null
        ? null
        : RecitersCatalogue.byId(entry.reciterId!);
    return (own ?? currentReciter).name(language);
  }

  /// «٣ مقاطع».
  String passages(Playlist playlist) {
    final n = playlist.entries.length;
    return l10n.playlistPassages(n, digits(n));
  }
}
