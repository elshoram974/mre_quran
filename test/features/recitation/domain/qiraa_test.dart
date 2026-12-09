import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/recitation/domain/qiraa.dart';

void main() {
  test('forEdition maps hafs and warsh, null for others', () {
    expect(Qiraa.forEdition(MushafEditions.hafs.id), Qiraa.hafs);
    expect(Qiraa.forEdition(MushafEditions.warsh.id), Qiraa.warsh);
    expect(Qiraa.forEdition(MushafEditions.shubah.id), isNull);
    expect(Qiraa.forEdition(MushafEditions.qalon.id), isNull);
    expect(Qiraa.forEdition(MushafEditions.douri.id), isNull);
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
