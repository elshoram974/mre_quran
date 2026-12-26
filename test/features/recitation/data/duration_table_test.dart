import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/application/clip_lengths.dart';
import 'package:mre_quran/features/recitation/data/duration_table.dart';
import 'package:mre_quran/features/recitation/data/duration_tables.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';

import '../../../helpers/per_ayah_reciters.dart';

void main() {
  usePerAyahReciters();
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every bundled table is the one listed, and reads', () async {
    final files = Directory('assets/recitation/durations')
        .listSync()
        .map((f) => f.uri.pathSegments.last.replaceAll('.bin', ''))
        .toSet();
    expect(files, durationTableSha256.keys.toSet());
    for (final MapEntry(key: id, value: checksum)
        in durationTableSha256.entries) {
      final bytes = File('assets/recitation/durations/$id.bin')
          .readAsBytesSync();
      expect(sha256.convert(bytes).toString(), checksum, reason: id);
      final reciter = RecitersCatalogue.byId(id)!;
      final table = (await readDurationTable(reciter))!;
      final last = table.surahs ? table.surah(114) : table.ayah(114, 6);
      expect(last, greaterThan(Duration.zero), reason: id);
    }
  });

  test('a table of the wrong size is refused', () {
    expect(
      () => DurationTable(Uint8List(8), surahs: true),
      throwsFormatException,
    );
  });

  test('a shipped length is exact, and cut as the file is played', () {
    final units = Uint16List(6236)..fillRange(0, 6236, 1000);
    final lengths = ClipLengths()
      ..addTable(
        'muaiqly',
        DurationTable(units.buffer.asUint8List(), surahs: false),
      );
    final muaiqly = RecitersCatalogue.byId('muaiqly')!;
    RecitationItem item(int surah, int ayah) =>
        RecitationItem(reciter: muaiqly, surah: surah, ayah: ayah);
    expect(lengths.exact(item(3, 1)), const Duration(seconds: 20));
    // Its file runs into the next ayah's words after 4.86 s (ClipCuts).
    expect(lengths.exact(item(7, 199)), const Duration(milliseconds: 4860));
    // What the player says later does not replace it.
    lengths.measured(
      item(3, 1),
      basmala: false,
      length: const Duration(seconds: 25),
    );
    expect(lengths.exact(item(3, 1)), const Duration(seconds: 20));
  });
}
