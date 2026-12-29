import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/ayah_video/data/video_exporter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/ayah_video/application/ayah_video_providers.dart';
import 'package:mre_quran/features/ayah_video/application/video_favourites.dart';
import 'package:mre_quran/features/ayah_video/domain/ayah_video.dart';

import '../../helpers/ayah_video_app.dart';
import '../../helpers/quran_fonts.dart';

class _Marks extends FavouriteBackgroundsStore {
  List<String> ids = [];

  @override
  Future<List<String>> load() async => ids;

  @override
  Future<void> save(List<String> now) async => ids = now;
}

void main() {
  setUpAll(() => loadQuranFonts(mushafScript: true, uiFont: true));

  for (final (name, size, locale, scale) in [
    ('compact Arabic, large text', const Size(360, 640), 'ar', 2.0),
    ('English', const Size(390, 844), 'en', 1.0),
    ('expanded', const Size(1280, 800), 'ar', 1.0),
  ]) {
    testWidgets('saved videos are watched, marked, saved, deleted: $name', (
      tester,
    ) async {
      final app = await pumpAyahVideo(
        tester,
        size: size,
        locale: Locale(locale),
        textScale: scale,
      );
      // Two videos to swipe between, each made from the editor.
      Future<void> press(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pump();
        await tester.tap(finder);
        await app.settle();
      }

      Future<void> ready() => app.until(
        () =>
            tester
                .widget<FilledButton>(find.byKey(const ValueKey('videoShare')))
                .onPressed !=
            null,
      );
      await ready();
      await press(find.byKey(const ValueKey('videoSaveNew')));
      await app.until(() => app.exporter.saved.isNotEmpty);
      expect(app.exporter.saved, hasLength(1));
      // What was said of the first goes before the button is pressed again.
      await tester.pump(const Duration(seconds: 10));
      await app.settle();
      await press(find.byKey(const ValueKey('videoSaveNew')));
      await app.until(() => app.exporter.saved.length > 1);
      // The same video is not made twice.
      expect(app.exporter.jobs, hasLength(1));
      expect(app.exporter.saved, hasLength(2));
      // What was said goes before the pages below it are pressed.
      await tester.pump(const Duration(seconds: 10));
      await app.settle();

      final made = app.container.read(madeVideosProvider).value!;
      await press(find.text(locale == 'ar' ? 'الآيات' : 'Ayahs'));
      await press(find.byKey(ValueKey('made-${made.single.id}')));
      await app.settle();
      expect(app.exporter.loops.last, made.single.path);
      await press(find.byKey(const ValueKey('videoFavourite')));
      await app.until(
        () => app.container.read(madeVideosProvider).value!.single.favourite,
      );
      expect(
        app.container.read(madeVideosProvider).value!.single.favourite,
        isTrue,
      );
      await press(find.byIcon(Icons.download_outlined));
      expect(app.exporter.saved, hasLength(3));
      // Where it went is what is said.
      expect(
        find.text(
          locale == 'ar'
              ? 'حُفظ الفيديو في «التنزيلات»'
              : 'The video was saved to Downloads',
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 10));
      await app.settle();
      app.exporter.place = SavedPlace.phone;
      await press(find.byIcon(Icons.download_outlined));
      expect(
        find.text(
          locale == 'ar'
              ? 'حُفظ الفيديو في هاتفك'
              : 'The video was saved to your phone',
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 10));
      await app.settle();
      await press(find.byIcon(Icons.delete_outline));
      await press(find.text(locale == 'ar' ? 'حذف' : 'Delete').last);
      await app.until(
        () => app.container.read(madeVideosProvider).value!.isEmpty,
      );
      expect(app.container.read(madeVideosProvider).value, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('backgrounds are watched, marked and taken: $name', (
      tester,
    ) async {
      final marks = _Marks();
      final app = await pumpAyahVideo(
        tester,
        size: size,
        locale: Locale(locale),
        textScale: scale,
        overrides: [favouriteBackgroundsStoreProvider.overrideWithValue(marks)],
      );
      Future<void> press(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pump();
        await tester.tap(finder);
        await app.settle();
      }

      await press(find.text(locale == 'ar' ? 'الخلفية' : 'Background'));
      await press(
        find.text(locale == 'ar' ? 'كل الخلفيات' : 'All backgrounds'),
      );
      await press(find.byKey(const ValueKey('videoBrowse')));
      await app.settle();
      await tester.fling(
        find.byType(PageView),
        Offset(locale == 'ar' ? 300 : -300, 0),
        1000,
      );
      await app.settle();
      await app.settle();
      await press(find.byKey(const ValueKey('videoFavourite')));
      expect(marks.ids, hasLength(1));
      final before = app.design.scene;
      await press(find.byKey(const ValueKey('videoUseBackground')));
      await app.settle();
      expect(app.design.scene, OfferedScene(marks.ids.single));
      expect(app.design.scene, isNot(before));
      expect(tester.takeException(), isNull);
    });
  }
}
