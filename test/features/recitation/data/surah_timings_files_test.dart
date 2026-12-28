import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/assets/app_assets.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/data/surah_timings_source.dart';
import 'package:mre_quran/features/recitation/domain/qiraa.dart';
import 'package:mre_quran/features/recitation/domain/reciter.dart';
import 'package:mre_quran/features/recitation/domain/surah_timings.dart';

/// Serves the asset files straight from the disk.
class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(Uint8List.fromList(File(key).readAsBytesSync()));
}

/// How many ayahs each surah has in the text of the reading with [edition];
/// the Hafs edition is drawn from its pages, so its text is Tanzil's.
Map<int, int> _counts(MushafEdition edition) {
  final counts = <int, int>{};
  final asset = edition.text?.asset ?? 'assets/quran/quran-uthmani.txt';
  for (final line in File(asset).readAsLinesSync()) {
    final parts = line.split('|');
    final surah = int.tryParse(parts.first);
    final ayah = parts.length > 1 ? int.tryParse(parts[1]) : null;
    if (surah == null || ayah == null) continue;
    if (ayah > (counts[surah] ?? 0)) counts[surah] = ayah;
  }
  return counts;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final reciters = RecitersCatalogue.all
      .where((reciter) => reciter.isSurahRecording)
      .toList();

  test('every reciter but one has a recording of each surah', () {
    expect(
      RecitersCatalogue.all.where((r) => !r.isSurahRecording).map((r) => r.id),
      ['warsh-dosary'],
    );
  });

  test('those with no file for each ayah are the ones chosen', () {
    expect(reciters.where((r) => !r.hasAyahClips).map((r) => r.id), [
      'salimi',
      'jalil',
      'baleela',
      'abkar',
      'kurdi',
      'luhaidan',
      'yamani',
      'oosi',
      'banna',
      'mustafa-ismail-surah',
      'shubah-hudhaify',
      'qalon-hudhaify',
      'qalon-husary',
      'douri-saltani',
      'douri-husary',
      'warsh-husary',
      'warsh-abdulbasit-surah',
      'warsh-dosary-surah',
    ]);
  });

  for (final reciter in reciters) {
    group(reciter.id, () {
      final file = File(AppAssets.surahTimings(reciter.id));

      test('the file is the one the catalogue holds the SHA-256 of', () {
        expect(file.existsSync(), isTrue);
        expect(
          sha256.convert(file.readAsBytesSync()).toString(),
          reciter.recording!.timingsSha256,
          reason: 'copy this into the reciter\'s entry after a new file',
        );
      });

      test('every surah has the ayahs of the reading, each later than the '
          'one before', () {
        final edition = MushafEditions.byId(
          Qiraa.byId(reciter.qiraaId).editionId,
        )!;
        // Parsing refuses a start that does not go forward, a gap or a repeat.
        final timings = SurahTimings.parse(file.readAsStringSync());
        final counts = _counts(edition);
        expect(timings.surahs, List<int>.generate(114, (i) => i + 1));
        for (var surah = 1; surah <= 114; surah++) {
          expect(
            timings.ayahCount(surah),
            counts[surah],
            reason: '${reciter.id} surah $surah in ${edition.id}',
          );
        }
      });

      test('the first ayah of a surah begins after the opening recited '
          'before it', () {
        final timings = SurahTimings.parse(file.readAsStringSync());
        for (var surah = 1; surah <= 114; surah++) {
          expect(timings.start(surah, 1), greaterThan(Duration.zero));
        }
      });

      test('the app reads and checks the file through its asset', () async {
        final timings = await readSurahTimings(reciter);
        expect(timings.ayahCount(2), greaterThan(0));
      });
    });
  }

  test('a file that is not the one the catalogue names is refused', () async {
    const stranger = Reciter(
      id: 'qalon-hudhaify',
      sheikhId: 'qalon-hudhaify',
      qiraaId: 'qalon',
      names: {'ar': 'x'},
      folder: 'x',
      kbps: 128,
      recording: SurahRecording(timingsSha256: 'not the hash'),
    );
    Object? refused;
    try {
      await readSurahTimings(stranger, bundle: _DiskBundle());
    } on StateError catch (error) {
      refused = error;
    }
    expect(refused, isA<StateError>());
    Object? noRecording;
    try {
      await readSurahTimings(
        RecitersCatalogue.byId('warsh-dosary')!,
        bundle: _DiskBundle(),
      );
    } on StateError catch (error) {
      noRecording = error;
    }
    expect(noRecording, isA<StateError>());
  });

  test('the shipped files are valid UTF-8 lines of numbers only', () {
    for (final reciter in reciters) {
      final text = utf8.decode(
        File(AppAssets.surahTimings(reciter.id)).readAsBytesSync(),
      );
      expect(RegExp(r'^(\d+\|\d+\|\d+\n)+$').hasMatch(text), isTrue);
    }
  });

  test(
    'the surah files the app serves are those the catalogue names',
    () {
      for (final reciter in reciters) {
        for (final MapEntry(key: surah, value: hosted)
            in reciter.recording!.hosted.entries) {
          final file = File(
            '../mre_quran_global/recitations/'
            '${reciter.recording!.folder ?? reciter.folder}/'
            '${surah.toString().padLeft(3, '0')}.mp3',
          );
          expect(file.existsSync(), isTrue, reason: file.path);
          expect(
            sha256.convert(file.readAsBytesSync()).toString(),
            hosted.sha256,
          );
        }
      }
    },
    skip: Directory('../mre_quran_global').existsSync()
        ? null
        : 'mre_quran_global is not beside',
  );
}
