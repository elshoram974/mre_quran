import 'dart:convert';

import '../domain/arbaeen.dart';

/// Turns the bundled file into the book, refusing one that is not whole.
abstract final class ArbaeenParser {
  /// Reads [source], the text of `assets/arbaeen/nawawi.ar.json`.
  static ArbaeenBook parse(String source) {
    final root = jsonDecode(source);
    if (root is! Map<String, Object?> || root['schema'] != 1) {
      throw const FormatException('Not the arbaeen file');
    }
    final list = root['hadiths'];
    if (list is! List<Object?> || list.length != ArbaeenBook.count) {
      throw const FormatException('The arbaeen file is not whole');
    }
    final hadiths = <Hadith>[];
    for (final entry in list) {
      if (entry is! Map<String, Object?>) {
        throw const FormatException('A hadith is not an object');
      }
      final number = entry['number'];
      final lead = entry['lead'];
      final spoken = entry['spoken'];
      final takhrij = entry['takhrij'];
      if (number != hadiths.length + 1 ||
          lead is! String ||
          spoken is! String ||
          takhrij is! String ||
          lead.isEmpty ||
          spoken.isEmpty ||
          takhrij.isEmpty) {
        throw FormatException('Hadith ${hadiths.length + 1} is not whole');
      }
      hadiths.add(
        Hadith(
          number: number as int,
          lead: lead,
          spoken: spoken,
          takhrij: takhrij,
        ),
      );
    }
    return ArbaeenBook(hadiths);
  }
}
