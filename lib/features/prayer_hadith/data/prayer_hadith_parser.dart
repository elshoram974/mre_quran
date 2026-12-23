import 'dart:convert';

import '../domain/prayer_hadith.dart';

/// Turns the bundled file into the book, refusing one that is not whole.
abstract final class PrayerHadithParser {
  /// Reads [source], the text of `assets/prayer_hadith/prayer_hadith.ar.json`.
  static PrayerHadithBook parse(String source) {
    final root = jsonDecode(source);
    if (root is! Map<String, Object?> || root['schema'] != 1) {
      throw const FormatException('Not the prayer hadith file');
    }
    final list = root['hadiths'];
    if (list is! List<Object?> || list.isEmpty) {
      throw const FormatException('The prayer hadith file is empty');
    }
    final ids = <String>{};
    final hadiths = <PrayerHadith>[];
    for (final entry in list) {
      final hadith = _hadith(entry);
      if (!ids.add(hadith.id)) {
        throw FormatException('The hadith ${hadith.id} comes twice');
      }
      hadiths.add(hadith);
    }
    return PrayerHadithBook(hadiths);
  }

  static PrayerHadith _hadith(Object? entry) {
    if (entry is! Map<String, Object?>) {
      throw const FormatException('A hadith is not an object');
    }
    final id = entry['id'];
    final text = entry['text'];
    final narrator = entry['narrator'];
    final refs = entry['refs'];
    final prayers = entry['prayers'];
    final moment = HadithMoment.values.asNameMap()[entry['when']];
    final slot = HadithSlot.tryParse(entry['slot']);
    final occasion = HadithOccasion.values.asNameMap()[entry['at']];
    if (id is! String ||
        text is! String ||
        narrator is! Map<String, Object?> ||
        refs is! List<Object?> ||
        prayers is! List<Object?> ||
        id.isEmpty ||
        text.isEmpty ||
        refs.isEmpty ||
        refs.length > 2 ||
        moment == null ||
        (slot == null && entry['slot'] != null) ||
        (occasion == null && entry['at'] != null)) {
      throw FormatException('The hadith $id is not whole');
    }
    final ar = narrator['ar'];
    final en = narrator['en'];
    if (ar is! String || en is! String || ar.isEmpty || en.isEmpty) {
      throw FormatException('The hadith $id has no narrator');
    }
    // `all` is the five daily prayers: the Friday prayer is named on its own.
    final names = prayers.length == 1 && prayers.first == 'all'
        ? [
            for (final slot in HadithSlot.values)
              if (slot != HadithSlot.jumuah) slot.name,
          ]
        : prayers;
    final suits = {for (final name in names) ?HadithSlot.tryParse(name)};
    if (suits.length != names.length ||
        (slot != null && !suits.contains(slot))) {
      throw FormatException('The hadith $id is shown where it does not suit');
    }
    return PrayerHadith(
      id: id,
      text: text,
      narratorAr: ar,
      narratorEn: en,
      refs: [for (final ref in refs) _ref(id, ref)],
      suits: suits,
      moment: moment,
      slot: slot,
      occasion: occasion,
    );
  }

  static HadithRef _ref(String id, Object? ref) {
    final collection = ref is Map<String, Object?>
        ? HadithCollection.values.asNameMap()[ref['book']]
        : null;
    final number = ref is Map<String, Object?> ? ref['number'] : null;
    if (collection == null || number is! int || number < 1) {
      throw FormatException('The hadith $id has a bad reference');
    }
    return HadithRef(collection, number);
  }
}
