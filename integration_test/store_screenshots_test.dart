import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/quran_app.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/hints/hints.dart';
import 'package:mre_quran/features/adhkar/application/adhkar_providers.dart';
import 'package:mre_quran/features/adhkar/application/favorites_provider.dart';
import 'package:mre_quran/features/adhkar/domain/adhkar_progress.dart';
import 'package:mre_quran/features/ayah_video/presentation/video_preview.dart';
import 'package:mre_quran/features/mushaf/application/reader_immersive_provider.dart';
import 'package:mre_quran/features/mushaf/application/reading_position_provider.dart';
import 'package:mre_quran/features/mushaf/presentation/ayah_share_sheet.dart';
import 'package:mre_quran/features/mushaf/presentation/tafsir_sheet.dart';
import 'package:mre_quran/features/prayer/application/place_providers.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/ayah_texts_provider.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_range.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/data/ayah_clip_url.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/ayah_clip.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/main.dart' as app;
import 'package:sensors_plus_platform_interface/sensors_plus_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [download], asked again when the network drops it.
Future<void> _retried(Future<Object?> Function() download) async {
  for (var tries = 1; ; tries++) {
    try {
      await download();
      return;
    } on Exception {
      if (tries == 5) rethrow;
      await Future<void>.delayed(Duration(seconds: tries));
    }
  }
}

/// A simulator has no compass: the phone lies flat, turned to the Qibla as
/// seen from Madinah (about 176° from true north, 172° from magnetic).
void _holdCompass(WidgetTester tester) {
  const heading = 172 * math.pi / 180;
  SensorsPlatform.instance = _FlatPhone();
  Timer? field;
  tester.binding.defaultBinaryMessenger.setMockStreamHandler(
    const EventChannel('net.mrecode.mre_quran/compass_field'),
    MockStreamHandler.inline(
      onListen: (_, events) {
        field = Timer.periodic(const Duration(milliseconds: 100), (_) {
          events.success(<double>[
            -30 * math.sin(heading),
            30 * math.cos(heading),
            -30,
          ]);
        });
      },
      // An event sent after the page has left fails the run.
      onCancel: (_) => field?.cancel(),
    ),
  );
  addTearDown(() => field?.cancel());
}

class _FlatPhone extends SensorsPlatform {
  @override
  Stream<AccelerometerEvent> accelerometerEventStream({
    Duration samplingPeriod = SensorInterval.normalInterval,
  }) => Stream<AccelerometerEvent>.periodic(
    const Duration(milliseconds: 100),
    (_) => AccelerometerEvent(0, 0, 9.81, DateTime.now()),
  );

  @override
  Stream<MagnetometerEvent> magnetometerEventStream({
    Duration samplingPeriod = SensorInterval.normalInterval,
  }) {
    const heading = 172 * math.pi / 180;
    return Stream<MagnetometerEvent>.periodic(
      const Duration(milliseconds: 100),
      (_) => MagnetometerEvent(
        -30 * math.sin(heading),
        30 * math.cos(heading),
        -30,
        DateTime.now(),
      ),
    );
  }
}

/// Walks the app through the screens the stores show, in Arabic and then in
/// English. When a screen is ready it prints `SHOT <language> <name>` and
/// holds still, so `tool/store_screenshots.py`, which runs this, can capture
/// the device's screen with its status bar. It makes no assertions about how
/// the screens look: the pictures are looked at.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('the store screenshots', (tester) async {
    // No invitation may stand over a picture.
    await SharedPreferencesAsync().setStringList('hints.dismissed', [
      for (final hint in AppHint.values) hint.name,
    ]);
    _holdCompass(tester);
    // The app installs its own error handlers; keep the test's.
    final testErrors = FlutterError.onError;
    await app.main();
    FlutterError.onError = (details) {
      // A debug-only rounding assert of the framework: a pager of 604 pages on
      // a screen of a fractional width. The picture is not affected.
      if (details.exceptionAsString().contains('not an even')) return;
      testErrors?.call(details);
    };

    // Not `pumpAndSettle`: a page still loading shimmers for as long as it
    // loads.
    Future<void> run(int seconds) async {
      for (var tenth = 0; tenth < seconds * 10; tenth++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await run(8);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(QuranApp)),
    );
    final router = container.read(routerProvider);
    final player = container.read(recitationControllerProvider.notifier);

    Future<void> settings(AppSettings Function(AppSettings) change) async {
      final now = container.read(settingsProvider).value!;
      await container.read(settingsProvider.notifier).save(change(now));
      await run(2);
    }

    Future<void> open(String path, {bool push = false}) async {
      if (push) {
        unawaited(router.push<void>(path));
      } else {
        router.go(path);
      }
      await run(3);
    }

    // Something kept on the phone, so the storage page shows what it is for.
    // Only the App Store's art takes that page.
    final store = container.read(ayahAudioStoreProvider);
    for (final (id, surah, ayahs) in [
      if (Platform.isIOS) ('alafasy', 1, 7),
      if (Platform.isIOS) ('alafasy', 36, 83),
      if (Platform.isIOS) ('alafasy', 67, 30),
      if (Platform.isIOS) ('husary', 55, 78),
      if (Platform.isIOS) ('minshawi', 78, 40),
    ]) {
      final reciter = RecitersCatalogue.byId(id)!;
      for (var first = 1; first <= ayahs; first += 8) {
        await Future.wait([
          for (var ayah = first; ayah < first + 8 && ayah <= ayahs; ayah++)
            _retried(
              () => store.save(
                id,
                surah,
                ayah,
                ayahClipUri(
                  reciter,
                  AyahClip(reciterId: id, surah: surah, ayah: ayah),
                ),
              ),
            ),
        ]);
      }
    }

    for (final language in ['ar', 'en']) {
      Future<void> shot(String name) async {
        await run(3);
        // ignore: avoid_print
        print('SHOT $language $name');
        await run(6);
      }

      await settings(
        (s) => s.copyWith(
          localeCode: language,
          theme: AppThemePreference.light,
          readerMode: ReaderMode.printed,
          tafsirBook: AppSettings.muyassarTafsir,
        ),
      );
      // A public place, so no one's own is shown.
      await container.read(prayerProvider.future);
      await container
          .read(prayerProvider.notifier)
          .setPlace(
            PrayerPlace(
              21.4225,
              39.8262,
              name: language == 'ar' ? 'مكة المكرمة' : 'Makkah',
            ),
          );

      await open(AppRoute.reader.path);
      container.read(readingPositionProvider.notifier).showPage(293);
      await run(6);
      // The page alone, as it is read.
      container.read(readerImmersiveProvider.notifier).hide();
      await shot('mushaf');
      container.read(readerImmersiveProvider.notifier).exit();

      // High on the page, so the player does not stand over what is recited.
      await player.playFromAyah(const AyahRef(17, 107));
      await run(6);
      await shot('listening');
      await player.stop();

      final text = await container.read(
        editionTextsProvider(MushafEditions.hafs).future,
      );
      final root = router.routerDelegate.navigatorKey.currentContext!;
      unawaited(
        showTafsir(root, MushafEditions.hafs, text!, const AyahRef(2, 255)),
      );
      await run(3);
      // On a short screen, as the Duo's outer one, this long ayah fills the
      // sheet and the picture would hold no tafsir.
      if (tester.view.physicalSize.height / tester.view.devicePixelRatio <
          700) {
        await tester.drag(
          find.byType(SheetAyahCard).first,
          const Offset(0, -260),
        );
      }
      await shot('tafsir');
      Navigator.of(root, rootNavigator: true).pop();
      await run(2);

      // Sharing: the sheet, and the ayahs chosen from their text.
      const shared = AyahRange(AyahRef(94, 5), AyahRef(94, 6));
      unawaited(showAyahShare(root, text, shared));
      await run(5);
      await shot('share');
      await tester.tap(find.byKey(const ValueKey('rangeOpen')).first);
      await run(3);
      await shot('share_choose');
      Navigator.of(root, rootNavigator: true).pop();
      await run(2);
      Navigator.of(root, rootNavigator: true).pop();
      await run(2);

      // The first of these opens over lightning, which comes with the app.
      await open(
        ayahVideoLocation(
          editionId: MushafEditions.hafs.id,
          range: const AyahRange(AyahRef(13, 12), AyahRef(13, 13)),
        ),
        push: true,
      );
      // The recitation comes from the network; without it nothing is ready.
      final ready = find.byKey(const ValueKey('videoShare'));
      for (var tries = 0; tries < 60; tries++) {
        if (ready.evaluate().isNotEmpty &&
            tester.widget<FilledButton>(ready).onPressed != null) {
          break;
        }
        await run(1);
      }
      await tester.tap(
        find.text(language == 'ar' ? 'الخلفية' : 'Background').first,
      );
      await run(3);
      await shot('video_edit');
      await tester.tap(find.byType(VideoFullButton));
      await shot('video_full');
      await tester.tap(find.byType(VideoFullButton));
      await run(2);
      router.pop();
      await run(2);

      await open(AppRoute.prayerTimes.path);
      await shot('prayer_times');

      await open(AppRoute.adhkarSessionPath('morning'), push: true);
      await shot('adhkar');
      router.pop();
      await run(2);

      final favourites = container.read(adhkarFavoritesProvider.notifier);
      if ((await container.read(adhkarFavoritesProvider.future)).isEmpty) {
        final catalog = await container.read(adhkarCatalogProvider.future);
        for (final collection in catalog.collections.take(3)) {
          for (final dhikr in collection.entries.skip(3).take(2)) {
            await favourites.toggle(AdhkarProgress.key(collection, dhikr));
          }
        }
      }
      await open(AppRoute.adhkarFavorites.path, push: true);
      await shot('adhkar_favourites');
      router.pop();
      await run(2);

      await open(AppRoute.listen.path);
      await shot('reciters');

      await open(AppRoute.recitationStorage.path, push: true);
      await shot('storage');
      router.pop();
      await run(2);

      await open(AppRoute.prayerCalendar.path, push: true);
      await shot('calendar');
      router.pop();
      await run(2);

      // Looked at from Madinah: the place above is the Kaaba itself, where a
      // direction to it means nothing.
      await container
          .read(prayerProvider.notifier)
          .setPlace(
            PrayerPlace(
              24.4672,
              39.6112,
              name: language == 'ar' ? 'المدينة المنورة' : 'Madinah',
            ),
          );
      // Each page keeps its own place; both are shown from the same one here.
      for (final owner in [PlaceOwner.mosques, PlaceOwner.qibla]) {
        await container
            .read(ownPlaceProvider(owner).notifier)
            .keep(
              PrayerPlace(
                24.4672,
                39.6112,
                name: language == 'ar' ? 'المدينة المنورة' : 'Madinah',
                takenAt: DateTime.now(),
              ),
            );
      }
      await open(AppRoute.mosques.path, push: true);
      // The mosques come from the network.
      await run(20);
      await shot('mosques');
      router.pop();
      await run(2);

      await open(AppRoute.qibla.path, push: true);
      await shot('qibla');
      router.pop();
      await run(2);

      await settings((s) => s.copyWith(theme: AppThemePreference.dark));
      await open(AppRoute.reader.path);
      container.read(readingPositionProvider.notifier).showPage(1);
      await run(6);
      container.read(readerImmersiveProvider.notifier).hide();
      await shot('night');
      container.read(readerImmersiveProvider.notifier).exit();
    }
  }, timeout: const Timeout(Duration(minutes: 40)));
}
