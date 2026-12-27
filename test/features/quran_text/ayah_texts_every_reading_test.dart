import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/ayah_texts_provider.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_range.dart';

import '../../helpers/ayah_range_app.dart';

void main() {
  for (final edition in MushafEditions.all) {
    testWidgets('${edition.id}: every ayah to choose has its words', (
      tester,
    ) async {
      final app = await pumpAyahRange(tester, home: const SizedBox());
      final text = await tester.runAsync(
        () => app.container.read(editionTextsProvider(edition).future),
      );
      // A reading without a text of its own offers no sharing.
      if (text == null) return;
      final order = AyahOrder.of(text);
      for (final surah in text.metadata.surahs) {
        for (var ayah = 1; ayah <= order.ayahCount(surah.number); ayah++) {
          final here = AyahRef(surah.number, ayah);
          expect(text.display(here), isNotEmpty, reason: '$here');
          text.mark(here);
        }
      }
    });
  }
}
