import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer_hadith/data/prayer_hadith_source.dart';

/// Every hadith of the reminders is a cut of a record that is kept whole,
/// word for word, in `tool/prayer_hadith_source.json`, and every record is
/// the one the pinned edition holds (the tool checks that against the
/// edition; this test checks the files that are committed agree).
void main() {
  Map<String, Object?> read(String path) =>
      jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;

  /// Only the Arabic letters: neither the vowel marks, the quotation marks
  /// nor the spaces of an edition differ from a cut's.
  String letters(String text) => String.fromCharCodes(
    text.runes.where(
      (rune) => rune >= 0x0621 && rune <= 0x064A && rune != 0x0640,
    ),
  );

  late Map<String, Object?> source;
  late List<Map<String, Object?>> entries;
  // A printed number may have several wordings: each one is a record.
  late Map<(String, int), List<String>> records;

  setUpAll(() {
    source = read('tool/prayer_hadith_source.json');
    entries = [
      for (final entry
          in read(PrayerHadithSource.assetPath)['hadiths']! as List<Object?>)
        entry! as Map<String, Object?>,
    ];
    records = {};
    for (final record in source['records']! as List<Object?>) {
      final fields = record! as Map<String, Object?>;
      records
          .putIfAbsent((
            fields['book']! as String,
            fields['number']! as int,
          ), () => [])
          .add(fields['text']! as String);
    }
  });

  test('the source names the editions and commit the adhkar already pin', () {
    final pins = read('tool/adhkar_spec.json');
    expect(source['ref'], pins['hadithApiRef']);
    final editions = source['editions']! as Map<String, Object?>;
    expect(editions.keys, ['ara-bukhari', 'ara-muslim']);
    for (final sha in editions.values) {
      expect(sha, matches(RegExp(r'^[0-9a-f]{64}$')));
    }
    expect(source['from'], 'https://github.com/fawazahmed0/hadith-api');
    expect(
      pins.toString(),
      allOf(
        contains(editions['ara-bukhari']),
        contains(editions['ara-muslim']),
      ),
    );
  });

  test('every number an entry cites is a record of the source', () {
    expect(entries.length, inInclusiveRange(40, 70));
    var cited = 0;
    for (final entry in entries) {
      final refs = entry['refs']! as List<Object?>;
      expect(refs, isNotEmpty, reason: '${entry['id']}');
      for (final ref in refs) {
        final ref_ = ref! as Map<String, Object?>;
        final key = (ref_['book']! as String, ref_['number']! as int);
        expect(records, contains(key), reason: '${entry['id']} cites $key');
        cited++;
      }
    }
    expect(cited, greaterThanOrEqualTo(entries.length));
  });

  test('every entry is a cut of the record it names first, word for word', () {
    for (final entry in entries) {
      final ref =
          (entry['refs']! as List<Object?>).first! as Map<String, Object?>;
      final wordings =
          records[(ref['book']! as String, ref['number']! as int)]!;
      final words = letters(entry['text']! as String);
      expect(words.length, greaterThanOrEqualTo(20), reason: '${entry['id']}');
      expect(
        wordings.any((record) => letters(record).contains(words)),
        isTrue,
        reason: '${entry['id']} is not in its record',
      );
    }
  });

  test('every record is cited: none is left over from an entry dropped', () {
    final cited = <(String, int)>{
      for (final entry in entries)
        for (final ref in entry['refs']! as List<Object?>)
          if (ref case {'book': final String book, 'number': final int number})
            (book, number),
    };
    expect(records.keys.where((key) => !cited.contains(key)), isEmpty);
    expect(cited.where((key) => !records.containsKey(key)), isEmpty);
  });

  test('only the two Sahihs are cited, and no entry is its own source', () {
    for (final key in records.keys) {
      expect(key.$1, anyOf('bukhari', 'muslim'));
      expect(key.$2, greaterThan(0));
    }
    final ids = entries.map((entry) => entry['id']).toList();
    expect(ids.toSet(), hasLength(ids.length));
  });
}
