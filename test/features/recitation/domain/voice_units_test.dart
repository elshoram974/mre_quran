import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/assets/app_assets.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_parser.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_source.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/tafsir_provider.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/clip_map.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';
import 'package:mre_quran/features/recitation/domain/reciter.dart';
import 'package:mre_quran/features/recitation/domain/surah_timings.dart';
import 'package:mre_quran/features/recitation/domain/voice_units.dart';

final Reciter _voice = RecitersCatalogue.byId('qalon-hudhaify')!;

RecitationItem _item(
  int surah,
  int ayah, {
  bool basmala = false,
  String? entry,
  AyahHalf? half,
}) => RecitationItem(
  reciter: _voice,
  surah: surah,
  ayah: ayah,
  hasBasmala: basmala,
  entryId: entry,
  half: half,
);

VoiceUnits _real(String name, String reciterId) {
  final timings = SurahTimings.parse(
    File(AppAssets.surahTimings(reciterId)).readAsStringSync(),
  );
  return VoiceUnits(
    ClipMap(
      parseHafsMap(
        File('assets/quran/riwayat/${name}_hafs.txt').readAsStringSync(),
      ),
      ayahCount: timings.ayahCount,
    ),
  );
}

/// Every Hafs ayah of every surah.
List<AyahRef> _hafsAyahs() {
  final metadata = QuranMetadataParser.parse(
    File(QuranMetadataSource.assetPath).readAsStringSync(),
  );
  return <AyahRef>[
    for (final surah in metadata.surahs)
      for (var ayah = 1; ayah <= surah.ayahCount; ayah++)
        AyahRef(surah.number, ayah),
  ];
}

void main() {
  final qalon = _real('qalon', 'qalon-hudhaify');
  final douri = _real('douri', 'douri-saltani');

  test('a reading that counts as Hafs divides nothing', () {
    final items = [_item(2, 1), _item(2, 2)];
    final divided = VoiceUnits.identity.divide(items);
    expect(divided.items, same(items));
    expect(divided.indexOf, [0, 1]);
    expect(VoiceUnits.identity.isIdentity, isTrue);
    expect(VoiceUnits.identity.ayahOf(_item(2, 2)), const AyahRef(2, 2));
    expect(VoiceUnits.identity.hafsItemsOf(_item(2, 2)), [_item(2, 2)]);
  });

  test('two Hafs ayahs the reading counts as one are played once', () {
    final divided = qalon.divide([_item(2, 1), _item(2, 2), _item(2, 3)]);
    expect(divided.items.map((i) => i.ayahRef), [
      const AyahRef(2, 1),
      const AyahRef(2, 3),
    ]);
    expect(divided.indexOf, [0, 0, 1]);
    expect(qalon.ayahOf(_item(2, 1)), const AyahRef(2, 1));
    expect(qalon.ayahOf(_item(2, 2)), const AyahRef(2, 1));
    expect(qalon.ayahOf(_item(2, 3)), const AyahRef(2, 2));
    expect(qalon.hafsItemsOf(divided.items.first), [_item(2, 1), _item(2, 2)]);
  });

  test('a Hafs ayah the reading counts as two is played as two parts', () {
    final divided = qalon.divide([_item(2, 255)]);
    expect(divided.items.map((i) => i.half), [AyahHalf.first, AyahHalf.second]);
    expect(divided.items.map((i) => i.ayahRef), [
      const AyahRef(2, 255),
      const AyahRef(2, 255),
    ]);
    expect(divided.indexOf, [0]);
    expect(divided.items.map(qalon.ayahOf), [
      const AyahRef(2, 253),
      const AyahRef(2, 254),
    ]);
    for (final part in divided.items) {
      expect(qalon.hafsItemsOf(part), [part]);
    }
  });

  test('only the half that is asked for is played, when one is asked', () {
    final second = _item(2, 255, half: AyahHalf.second);
    expect(qalon.divide([second]).items, [second]);
    expect(qalon.ayahOf(second), const AyahRef(2, 254));
    expect(qalon.ayahsOf(const AyahRef(2, 255)), [
      const AyahRef(2, 253),
      const AyahRef(2, 254),
    ]);
  });

  test('a Hafs ayah whose second part the map does not list is still two', () {
    // Qalun's 3:3 is listed (Hafs 3:4) and its 3:4 is not: its Hafs namesake.
    expect(qalon.ayahsOf(const AyahRef(3, 4)), [
      const AyahRef(3, 3),
      const AyahRef(3, 4),
    ]);
    expect(qalon.ayahsOf(const AyahRef(1, 7)), [
      const AyahRef(1, 6),
      const AyahRef(1, 7),
    ]);
    final divided = qalon.divide([_item(1, 7)]);
    expect(divided.items.map((i) => i.half), [AyahHalf.first, AyahHalf.second]);
    expect(divided.items.map(qalon.ayahOf), [
      const AyahRef(1, 6),
      const AyahRef(1, 7),
    ]);
  });

  test('the Basmala of Al-Fatiha is no ayah of Qalun or Ad-Douri', () {
    for (final units in [qalon, douri]) {
      final divided = units.divide([_item(1, 1, basmala: true), _item(1, 2)]);
      expect(divided.items.map((i) => i.ayahRef), [const AyahRef(1, 2)]);
      expect(divided.indexOf, [0, 0]);
      expect(units.ayahOf(_item(1, 1)), isNull);
    }
  });

  test('the Basmala of a surah is not carried to a unit that is not first', () {
    final divided = qalon.divide([
      _item(2, 1, basmala: true),
      _item(2, 2, basmala: true),
    ]);
    expect(divided.items, hasLength(1));
    expect(divided.items.single.hasBasmala, isTrue);
  });

  test('items of different playlist entries are never joined', () {
    final divided = qalon.divide([
      _item(2, 1, entry: 'a'),
      _item(2, 2, entry: 'b'),
    ]);
    expect(divided.items.map((i) => i.entryId), ['a', 'b']);
    expect(divided.indexOf, [0, 1]);
  });

  test('Ad-Douri splits and joins around the ayah that is both (18:83)', () {
    final items = [for (var a = 82; a <= 86; a++) _item(18, a)];
    final divided = douri.divide(items);
    expect(divided.items, isNotEmpty);
    for (final unit in divided.items) {
      expect(douri.ayahOf(unit), isNotNull);
    }
    // Every ayah of the reading is said once, in order.
    final ayahs = divided.items.map(douri.ayahOf).toList();
    expect(ayahs.toSet(), hasLength(ayahs.length));
    expect(
      [...ayahs]..sort(),
      ayahs,
      reason: 'the units follow the reading order',
    );
  });

  for (final (name, units, edition) in [
    ('Qalun', qalon, MushafEditions.qalon),
    ('Ad-Douri', douri, MushafEditions.douri),
  ]) {
    test('$name: every Hafs ayah is heard and every ayah of the reading is '
        'played once, with nothing left out', () {
      final hafs = _hafsAyahs();
      expect(hafs, hasLength(6236));
      final units0 = units.divide([
        for (final a in hafs) _item(a.surah, a.ayah),
      ]);
      final said = units0.items.map(units.ayahOf).toList();
      expect(said.whereType<AyahRef>(), hasLength(said.length));
      expect(said.toSet(), hasLength(said.length), reason: 'none twice');

      // Each ayah of the reading's own text is one unit.
      final text = <AyahRef>{};
      for (final line in File(edition.text!.asset).readAsLinesSync()) {
        final parts = line.split('|');
        final surah = int.tryParse(parts.first);
        final ayah = parts.length > 1 ? int.tryParse(parts[1]) : null;
        if (surah != null && ayah != null) text.add(AyahRef(surah, ayah));
      }
      expect(said.toSet(), text);

      // Putting each unit back gives the Hafs ayahs again, but for the
      // Basmala of Al-Fatiha, which the reading does not say.
      final back = <AyahRef>{
        for (final unit in units0.items)
          for (final item in units.hafsItemsOf(unit)) item.ayahRef,
      };
      expect(back, {
        for (final a in hafs)
          if (a != const AyahRef(1, 1)) a,
      });

      // The place of each item is that of a unit that says its words.
      for (final (i, a) in hafs.indexed) {
        if (a == const AyahRef(1, 1)) continue;
        final unit = units0.items[units0.indexOf[i]];
        expect(
          units.hafsItemsOf(unit).map((e) => e.ayahRef),
          contains(a),
          reason: '$name $a',
        );
      }
    });
  }
}
