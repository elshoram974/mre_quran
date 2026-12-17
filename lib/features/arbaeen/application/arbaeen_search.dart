import '../../../core/search/search_folding.dart';
import '../domain/arbaeen.dart';

/// The hadith of [book] whose narrator or words hold every word of [query],
/// found without tashkeel, whatever the spelling of the alef or the ya. The
/// takhrij is left out: it names books, not what was said.
List<Hadith> searchHadith(ArbaeenBook book, String query) {
  final words = foldForSearch(query)
      .split(' ')
      .where((word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) return const [];
  return [
    for (final hadith in book.hadiths)
      if (_holds(foldForSearch('${hadith.lead} ${hadith.spoken}'), words))
        hadith,
  ];
}

bool _holds(String folded, List<String> words) => words.every(folded.contains);
