import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/presentation/recitation_picker_sheet.dart';

import '../../../helpers/recitation_bar_app.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  final reciters = RecitersCatalogue.of('hafs');
  final other = reciters[1];

  Future<RecitationBarHarness> choose(
    WidgetTester tester, {
    bool saved = false,
  }) async {
    final h = await pumpRecitationBar(tester);
    await h.controller.playHafsAyah(2, 255);
    await _settle(tester);
    if (saved) {
      h.store.saved.add('${other.id}/2/255');
    }
    await tester.tap(find.byTooltip('تغيير القارئ'));
    await _settle(tester);
    final (name, _) = ReciterPickerSheet.splitName(other.name('ar'));
    await tester.tap(find.text(name).first);
    await _settle(tester);
    return h;
  }

  testWidgets('says the voice needs the internet; cancel changes nothing', (
    tester,
  ) async {
    final h = await choose(tester);
    expect(find.byKey(const ValueKey('voice-change')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('voice-cancel')));
    await _settle(tester);
    expect(h.state.item!.reciter, reciters.first);
    expect(h.state.item!.ayahRef, const AyahRef(2, 255));
  });

  testWidgets('change goes on in the new voice', (tester) async {
    final h = await choose(tester);
    await tester.tap(find.byKey(const ValueKey('voice-change')));
    await _settle(tester);
    expect(h.state.item!.reciter, other);
  });

  testWidgets('no question when it is saved', (tester) async {
    final h = await choose(tester, saved: true);
    expect(find.byKey(const ValueKey('voice-change')), findsNothing);
    expect(h.state.item!.reciter, other);
  });
}
