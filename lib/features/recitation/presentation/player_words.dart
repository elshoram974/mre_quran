import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/time/clock_text.dart';
import '../../../core/l10n/l10n.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../domain/recitation_item.dart';

/// The words the players show for a recording, in the app's language and
/// digits, such as «سورة البقرة · آية ٢٥٥».
class PlayerWords {
  /// Creates words from the pieces they are made of.
  const PlayerWords({
    required this.l10n,
    required this.languageCode,
    required this.digits,
    required this.metadata,
  });

  /// Reads what the words need from [context] and [ref]; watching them, so a
  /// change of language or digits rebuilds the caller.
  factory PlayerWords.watch(BuildContext context, WidgetRef ref) => PlayerWords(
    l10n: context.l10n,
    languageCode: Localizations.localeOf(context).languageCode,
    digits: ref.watch(displayDigitsFormatterProvider),
    metadata: ref.watch(quranMetadataProvider).value,
  );

  /// The localised strings.
  final AppLocalizations l10n;

  /// `ar` or `en`.
  final String languageCode;

  /// Writes a number's digits the way the person chose.
  final String Function(String) digits;

  /// The surah and juz data, or null while it loads.
  final QuranMetadata? metadata;

  /// «سورة البقرة» of [item].
  String surah(RecitationItem item) {
    final data = metadata;
    final name = data == null
        ? digits('${item.surah}')
        : data.surahs[item.surah - 1].nameIn(languageCode);
    return l10n.surahTitle(name);
  }

  /// «آية ٢٥٥», or «البسملة» while the [basmala] that opens a surah plays.
  String part(RecitationItem item, {bool basmala = false}) =>
      basmala ? l10n.basmalaName : l10n.ayahNumber(digits('${item.ayah}'));

  /// «سورة البقرة · آية ٢٥٥».
  String title(RecitationItem item, {bool basmala = false}) =>
      '${surah(item)} · ${part(item, basmala: basmala)}';

  /// «الجزء ٣» of [item], or null while the data loads.
  String? juz(RecitationItem item) {
    final data = metadata;
    if (data == null) return null;
    return l10n.juzTitle(digits('${data.juzOf(item.ayahRef)}'));
  }

  /// A running time, «٢:٠٥», with hours and days once it is that long;
  /// shaped like [widest] when that is the total beside it.
  String time(Duration? value, {Duration? widest}) => value == null
      ? l10n.playerTimeUnknown
      : digits(clockText(value, widest: widest));
}
