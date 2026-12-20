import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/data/pack_unpacker.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';

void main() {
  test('a part is matched to its edition by the folder it goes to', () {
    for (final edition in MushafEditions.all) {
      expect(editionOfFolder('mushaf/svg/${edition.id}/pack'), edition);
    }
    expect(editionOfFolder('mushaf/svg/other/pack'), isNull);
  });
}
