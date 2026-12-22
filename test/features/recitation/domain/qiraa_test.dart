import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/recitation/domain/qiraa.dart';

void main() {
  test('every Mushaf edition has its own qiraa, in the editions order', () {
    expect(Qiraa.forEdition(MushafEditions.hafs.id), Qiraa.hafs);
    expect(Qiraa.forEdition(MushafEditions.shubah.id), Qiraa.shubah);
    expect(Qiraa.forEdition(MushafEditions.warsh.id), Qiraa.warsh);
    expect(Qiraa.forEdition(MushafEditions.qalon.id), Qiraa.qalon);
    expect(Qiraa.forEdition(MushafEditions.douri.id), Qiraa.douri);
    expect(Qiraa.forEdition('another-kfqc'), isNull);
    expect(
      Qiraa.all.map((q) => q.editionId),
      MushafEditions.all.map((e) => e.id),
    );
  });

  test('byId finds or throws', () {
    expect(Qiraa.byId('warsh'), Qiraa.warsh);
    expect(() => Qiraa.byId('x'), throwsStateError);
  });

  test('name falls back to Arabic', () {
    expect(Qiraa.hafs.name('en'), 'Hafs from Asim');
    expect(Qiraa.hafs.name('fr'), 'حفص عن عاصم');
  });
}
