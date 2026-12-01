import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/data/svg_page_compiler.dart';
import 'package:mre_quran/features/mushaf/data/svg_page_store.dart';
import 'package:mre_quran/features/mushaf/domain/svg_page.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';

import '../../helpers/svg_page_fixtures.dart';

void main() {
  const request = (page: 3, stretch: 1000);

  ProviderContainer container() {
    final container = ProviderContainer(
      overrides: [
        printedEditionProvider.overrideWithValue(MushafEditions.hafs),
        svgPageStoreProvider.overrideWith((ref, edition) => _PictureStore()),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('a page prepared afresh keeps the view that shows it', () async {
    final pages = container();
    // A first view prepares the page and goes; the page stays ready.
    final first = pages.listen(svgPageProvider(request), (_, _) {});
    await pages.read(svgPageProvider(request).future);
    first.close();
    // The page is made anew while nothing shows it (a change of reading or
    // of mode, or a retry), and the old one is gone.
    pages.invalidate(svgPageProvider);
    await pumpEventQueue();

    // A view shows it again, and it is prepared afresh and kept ready.
    final view = pages.listen(svgPageProvider(request), (_, _) {});
    await pages.read(svgPageProvider(request).future);
    await pumpEventQueue();

    // Letting the old page go must not take the new one, and the view's
    // hold on it, with it.
    expect(view.closed, isFalse);
    expect(view.read().value, isA<SvgPagePicture>());
  });

  test(
    'a page let go from the list of pages kept ready keeps its view',
    () async {
      final pages = container();
      final first = pages.listen(svgPageProvider(request), (_, _) {});
      await pages.read(svgPageProvider(request).future);
      first.close();
      pages.invalidate(svgPageProvider);
      await pumpEventQueue();
      final view = pages.listen(svgPageProvider(request), (_, _) {});
      await pages.read(svgPageProvider(request).future);
      // Sixteen other pages push the oldest holds out of the list.
      for (var page = 10; page < 26; page++) {
        final other = (page: page, stretch: 1000);
        final sub = pages.listen(svgPageProvider(other), (_, _) {});
        await pages.read(svgPageProvider(other).future);
        sub.close();
      }
      await pumpEventQueue();
      expect(view.closed, isFalse);
      expect(view.read().value, isA<SvgPagePicture>());
    },
  );
}

/// Prepares every page from the bundled test page, at once.
class _PictureStore extends Fake implements SvgPageStore {
  @override
  Future<SvgPagePicture> page(int page, {double stretch = 1}) async =>
      SvgPageCompiler.compile(fixturePage(3), stretch: stretch);
}
