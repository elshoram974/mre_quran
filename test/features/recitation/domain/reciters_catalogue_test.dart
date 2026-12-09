import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/qiraa.dart';
import 'package:mre_quran/features/recitation/domain/reciter.dart';

void main() {
  test('ids and folders are unique', () {
    final List<Reciter> all = RecitersCatalogue.all;
    expect(all.map((Reciter r) => r.id).toSet().length, all.length);
    expect(all.map((Reciter r) => r.folder).toSet().length, all.length);
  });

  test('every reciter has a known qiraa and every qiraa has reciters', () {
    for (final Reciter r in RecitersCatalogue.all) {
      expect(Qiraa.byId(r.qiraaId), isNotNull);
    }
    for (final Qiraa q in Qiraa.all) {
      expect(RecitersCatalogue.of(q.id), isNotEmpty);
    }
  });

  test('warsh reciters have no basmala file', () {
    for (final Reciter r in RecitersCatalogue.of('warsh')) {
      expect(r.basmalaFile, isNull);
    }
  });

  test('lookup and defaults', () {
    expect(RecitersCatalogue.byId('alafasy')!.folder, 'Alafasy_128kbps');
    expect(RecitersCatalogue.byId('nope'), isNull);
    expect(RecitersCatalogue.defaultOf('hafs').id, 'alafasy');
    expect(RecitersCatalogue.defaultOf('warsh').id, 'warsh-dosary');
  });
}
