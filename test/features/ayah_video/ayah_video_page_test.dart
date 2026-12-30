import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/ayah_video/application/ayah_video_providers.dart';
import 'package:mre_quran/features/ayah_video/application/video_editor.dart';
import 'package:mre_quran/features/ayah_video/application/video_matches.dart';
import 'package:mre_quran/features/ayah_video/domain/ayah_video.dart';
import 'package:mre_quran/features/ayah_video/domain/video_sound.dart';
import 'package:mre_quran/features/ayah_video/domain/made_video.dart';
import 'package:mre_quran/features/ayah_video/presentation/made_videos.dart';
import 'package:mre_quran/features/ayah_video/presentation/saved_videos_page.dart';
import 'package:mre_quran/features/ayah_video/presentation/ayah_video_page.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/mushaf/presentation/ayah_share_sheet.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/ayah_texts_provider.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_range.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';

import '../../helpers/ayah_video_app.dart';
import '../../helpers/quran_fonts.dart';

void main() {
  setUpAll(() => loadQuranFonts(mushafScript: true, uiFont: true));

  Finder share() => find.byKey(const ValueKey('videoShare'));

  /// Waits for the voice and its sounds to be on the phone, which takes longer
  /// than a fixed wait on a busy machine.
  Future<void> ready(AyahVideoHarness app) => app.until(
    () => app.tester.widget<FilledButton>(share()).onPressed != null,
  );
  Finder inStepper(String key, IconData icon) => find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byIcon(icon),
  );

  Future<void> tab(AyahVideoHarness app, String name) async {
    await app.tester.tap(find.text(name));
    await app.settle(6);
  }

  testWidgets('opens ready, on what suits the ayah and is on the phone', (
    tester,
  ) async {
    final app = await pumpAyahVideo(tester);
    expect(app.design.scene, const OfferedScene('clouds'));
    expect(app.design.sounds, isEmpty);
    await ready(app);
    expect(tester.widget<FilledButton>(share()).onPressed, isNotNull);
    expect(app.exporter.loops.single, contains('clouds'));
  });

  testWidgets(
    'an ayah is added at either end, and the video is cut at a stop',
    (tester) async {
      final app = await pumpAyahVideo(
        tester,
        range: const AyahRange.single(AyahRef(2, 255)),
      );
      await app.openAyahs();
      await tester.tap(inStepper('rangeEnd', Icons.add));
      await app.settle();
      expect(
        app.design.range,
        const AyahRange(AyahRef(2, 255), AyahRef(2, 256)),
      );
      await tester.tap(inStepper('rangeEnd', Icons.remove));
      await app.settle();
      expect(app.design.range.isSingle, isTrue);
      await tester.ensureVisible(inStepper('videoStopsAt', Icons.remove));
      await tester.pump();
      await tester.tap(inStepper('videoStopsAt', Icons.remove));
      await app.settle();
      expect(app.design.lastWord, isNotNull);
      await tester.ensureVisible(inStepper('videoStartsAt', Icons.add));
      await tester.pump();
      await tester.tap(inStepper('videoStartsAt', Icons.add));
      await app.settle();
      expect(app.design.firstWord, greaterThan(0));
      expect(app.design.lastWord, greaterThan(app.design.firstWord));
    },
  );

  testWidgets('the sound of what is shown goes under the recitation', (
    tester,
  ) async {
    final app = await pumpAyahVideo(
      tester,
      range: const AyahRange(AyahRef(13, 12), AyahRef(13, 13)),
    );
    expect(app.design.scene, const OfferedScene('lightning'));
    await tab(app, 'الصوت');
    final nature = find.descendant(
      of: find.byKey(const ValueKey('videoNature')),
      matching: find.byType(Switch),
    );
    Future<void> press(Finder what) async {
      await tester.ensureVisible(what);
      await tester.pump();
      await tester.tap(what);
      await app.settle();
    }

    // Turned on, it is the sound of what is shown; another can join it.
    await press(nature);
    expect(app.design.sounds.keys, [VideoSound.thunder]);
    await press(find.byKey(const ValueKey('videoSound-birds')));
    expect(app.design.sounds.keys, [VideoSound.thunder, VideoSound.birds]);
    final preview =
        app.container.read(previewSoundProvider) as FakePreviewSound;
    // The sounds' files are fetched first, which a slow machine takes longer
    // over.
    await app.until(() => preview.nature.length == 2);
    expect(preview.nature, hasLength(2));
    await ready(app);
    await tester.tap(share());
    await app.until(() => app.sharer.videos.isNotEmpty);
    final job = app.exporter.jobs.single;
    expect(job.sounds.map((sound) => sound.path.split('_').last), [
      'thunder.m4a',
      'birds.m4a',
    ]);
    await press(nature);
    expect(app.design.sounds, isEmpty);
  });

  testWidgets('a starred reciter is one press away', (tester) async {
    final app = await pumpAyahVideo(tester);
    await tester.runAsync(
      () => app.container
          .read(recitationPrefsProvider.notifier)
          .toggleFavouriteSheikh('husary'),
    );
    await tab(app, 'الصوت');
    await tester.tap(find.byKey(const ValueKey('videoStarred-husary')));
    await app.settle();
    expect(RecitersCatalogue.byId(app.design.reciterId)!.sheikhId, 'husary');
  });

  testWidgets('a video is made once, kept, and shared again as it is', (
    tester,
  ) async {
    final app = await pumpAyahVideo(tester);
    await ready(app);
    await tester.tap(share());
    await app.until(() => app.sharer.videos.isNotEmpty);
    expect(app.exporter.jobs, hasLength(1));
    expect(app.exporter.jobs.single.lines, isNotEmpty);
    expect(app.sharer.videos, hasLength(1));
    await app.openAyahs();
    await app.until(() => find.byType(MadeVideosStrip).evaluate().isNotEmpty);
    expect(find.byType(MadeVideosStrip), findsOneWidget);
    await ready(app);
    await tester.tap(share());
    await app.settle();
    expect(app.exporter.jobs, hasLength(1));
    expect(app.sharer.videos, hasLength(2));
  });

  testWidgets('the making is shown and can be stopped', (tester) async {
    final app = await pumpAyahVideo(tester);
    app.exporter.hold = Completer();
    await ready(app);
    await tester.tap(share());
    await app.until(() => app.exporter.jobs.isNotEmpty);
    expect(find.textContaining('نجهّز'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('videoStop')));
    await app.settle();
    expect(share(), findsOneWidget);
    expect(app.sharer.videos, isEmpty);
    expect(find.byType(MadeVideosStrip), findsNothing);
  });

  testWidgets('with no network it says so and shares nothing', (tester) async {
    final app = await pumpAyahVideo(tester, online: false);
    expect(find.textContaining('تعذّر تحميل التلاوة'), findsOneWidget);
    expect(tester.widget<FilledButton>(share()).onPressed, isNull);
    await app.settle(2);
  });

  testWidgets('a background that cannot be had is said, not silent', (
    tester,
  ) async {
    final app = await pumpAyahVideo(tester);
    await tab(app, 'الخلفية');
    // Not on the phone: the second that suits 27:88.
    // Along the strip, past the Mushaf's page and the first of them; held by
    // its widget, as scrolling to it lets the first go.
    final second = find.byWidget(
      tester.widget(find.bySemanticsLabel(RegExp('سحاب وسماء')).at(1)),
    );
    await tester.ensureVisible(second);
    await tester.pump();
    await tester.tap(second);
    await app.settle();
    expect(app.design.scene, isNot(const OfferedScene('clouds')));
    expect(find.textContaining('تعذّر تحميل الخلفية'), findsOneWidget);
    expect(tester.widget<FilledButton>(share()).onPressed, isNull);
  });

  for (final (name, size, locale, dark, scale) in [
    ('compact Arabic', const Size(360, 640), 'ar', false, 1.0),
    ('compact large text', const Size(390, 844), 'ar', true, 2.0),
    ('English', const Size(390, 844), 'en', false, 1.3),
    ('on its side', const Size(844, 390), 'ar', false, 1.0),
    ('medium', const Size(700, 1000), 'ar', true, 1.0),
    ('expanded', const Size(1280, 800), 'en', false, 1.0),
  ]) {
    testWidgets('every tab fits: $name', (tester) async {
      final app = await pumpAyahVideo(
        tester,
        range: const AyahRange.single(AyahRef(2, 255)),
        size: size,
        locale: Locale(locale),
        dark: dark,
        textScale: scale,
      );
      for (final name
          in locale == 'ar'
              ? ['الخلفية', 'الصوت', 'الشكل', 'الآيات']
              : ['Background', 'Sound', 'Style', 'Ayahs']) {
        await tester.ensureVisible(find.text(name));
        await tab(app, name);
        expect(tester.takeException(), isNull);
      }
    });
  }

  for (final (name, locale, scale) in [
    ('Arabic', 'ar', 1.0),
    ('English, large text', 'en', 2.0),
  ]) {
    testWidgets('picked videos are deleted only once sure: $name', (
      tester,
    ) async {
      final folder = Directory.systemTemp.createTempSync('ayah_video');
      addTearDown(() => folder.deleteSync(recursive: true));
      final editor = await pumpAyahVideo(tester, folder: folder);
      await ready(editor);
      await tester.tap(share());
      await editor.until(() => editor.sharer.videos.isNotEmpty);
      await tester.pumpWidget(const SizedBox());
      final film = File(
        '${folder.path}/ayah_video_backgrounds/canyon_rain-4825d37f18ba.mp4',
      )..createSync(recursive: true);
      film.writeAsBytesSync(List.filled(1264254, 1));
      final app = await pumpAyahVideo(
        tester,
        folder: folder,
        locale: Locale(locale),
        textScale: scale,
        home: const SavedVideosPage(),
      );
      final background = find.byKey(
        const ValueKey('videoBackgroundSaved-canyon_rain'),
      );
      List<MadeVideo> made() =>
          app.container.read(madeVideosProvider).value ?? const [];
      await app.until(
        () => made().isNotEmpty && background.evaluate().isNotEmpty,
      );
      await tester.tap(find.byKey(const ValueKey('videos-select')));
      await app.settle(6);
      await tester.tap(find.byKey(const ValueKey('selection-all')));
      await app.settle(6);
      expect(tester.takeException(), isNull);
      final delete = find.byKey(const ValueKey('videos-selection-delete'));
      final cancel = locale == 'ar' ? 'إلغاء' : 'Cancel';
      await tester.tap(delete);
      await app.settle(6);
      await tester.tap(find.widgetWithText(FilledButton, cancel));
      await app.settle(6);
      expect(made(), hasLength(1));
      expect(film.existsSync(), isTrue);
      await tester.tap(delete);
      await app.settle(6);
      await tester.tap(
        find.widgetWithText(TextButton, locale == 'ar' ? 'حذف' : 'Delete'),
      );
      await app.until(() => made().isEmpty && !film.existsSync());
      expect(made(), isEmpty);
      expect(film.existsSync(), isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('made videos and backgrounds are on their page', (tester) async {
    final folder = Directory.systemTemp.createTempSync('ayah_video');
    addTearDown(() => folder.deleteSync(recursive: true));
    final editor = await pumpAyahVideo(tester, folder: folder);
    await ready(editor);
    await tester.tap(share());
    await editor.until(() => editor.sharer.videos.isNotEmpty);
    await tester.pumpWidget(const SizedBox());
    final app = await pumpAyahVideo(
      tester,
      folder: folder,
      home: const SavedVideosPage(),
    );
    await app.until(() => find.textContaining('النمل').evaluate().isNotEmpty);
    await tester.tap(find.textContaining('النمل'));
    await app.settle(6);
    await tester.tap(find.text('حذف'));
    await app.settle(6);
    await tester.tap(find.text('حذف').last);
    await app.until(() => find.textContaining('النمل').evaluate().isEmpty);
    expect(find.textContaining('النمل'), findsNothing);
  });

  testWidgets('a downloaded background is listed, and deleted once sure', (
    tester,
  ) async {
    final folder = Directory.systemTemp.createTempSync('ayah_video');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File(
      '${folder.path}/ayah_video_backgrounds/canyon_rain-4825d37f18ba.mp4',
    )..createSync(recursive: true);
    file.writeAsBytesSync(List.filled(1264254, 1));
    final app = await pumpAyahVideo(
      tester,
      folder: folder,
      home: const SavedVideosPage(),
    );
    final tile = find.byKey(const ValueKey('videoBackgroundSaved-canyon_rain'));
    await app.until(() => tile.evaluate().isNotEmpty);
    // Chosen from here, it is what the next video is over.
    app.container
        .read(nextVideoBackgroundProvider.notifier)
        .pick('canyon_rain');
    final other = videoEditorProvider(app.start);
    final held = app.container.listen(other, (_, _) {});
    await app.until(() => app.container.read(other).hasValue);
    expect(
      app.container.read(other).value!.scene,
      const OfferedScene('canyon_rain'),
    );
    held.close();
    await tester.tap(tile);
    await app.settle(6);
    expect(find.text('مشاهدة'), findsOneWidget);
    expect(find.text('استخدم هذه الخلفية'), findsOneWidget);
    await tester.tap(find.text('حذف'));
    await app.settle(6);
    expect(file.existsSync(), isTrue);
    await tester.tap(find.text('حذف').last);
    await app.until(() => !file.existsSync());
    await app.until(() => tile.evaluate().isEmpty);
    expect(tile, findsNothing);
  });

  for (final (name, size, locale, scale) in [
    ('compact Arabic, large text', const Size(360, 640), 'ar', 2.0),
    ('English', const Size(390, 844), 'en', 1.0),
  ]) {
    testWidgets('the ayahs are shared as sound: $name', (tester) async {
      final app = await pumpAyahVideo(
        tester,
        size: size,
        locale: Locale(locale),
        textScale: scale,
        home: Consumer(
          builder: (context, ref, _) => Scaffold(
            body: TextButton(
              onPressed: () async => showAyahShare(
                context,
                (await ref.read(
                  editionTextsProvider(MushafEditions.hafs).future,
                ))!,
                const AyahRange.single(AyahRef(27, 88)),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await app.settle();
      final button = find.byKey(const ValueKey('shareAudio'));
      await tester.ensureVisible(button);
      await tester.pump();
      await tester.tap(button);
      await app.until(() => app.sharer.sounds.isNotEmpty);
      expect(app.exporter.heard.single.voices, isNotEmpty);
      expect(app.sharer.sounds.single, app.exporter.heard.single.output);
      expect(app.sharer.sounds.single, endsWith('quran-27-88-27-88.m4a'));
      expect(tester.takeException(), isNull);
    });
  }

  for (final supported in [true, false]) {
    testWidgets('«فيديو» is offered where it can be made: $supported', (
      tester,
    ) async {
      final app = await pumpAyahVideo(
        tester,
        supported: supported,
        home: Consumer(
          builder: (context, ref, _) => Scaffold(
            body: TextButton(
              onPressed: () async => showAyahShare(
                context,
                (await ref.read(
                  editionTextsProvider(MushafEditions.hafs).future,
                ))!,
                const AyahRange.single(AyahRef(27, 88)),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await app.settle();
      final button = find.byKey(const ValueKey('shareVideo'));
      expect(button, supported ? findsOneWidget : findsNothing);
      if (!supported) return;
      await tester.ensureVisible(button);
      await tester.pump();
      await tester.tap(button);
      await app.settle();
      expect(find.byType(AyahVideoPage), findsOneWidget);
      expect(find.byType(AyahShareSheet), findsNothing);
    });
  }

  test('what an ayah names chooses its background', () {
    expect(suggestionFor([const AyahRef(11, 42)])!.backgrounds, [
      'surf_grey',
      'waves',
    ]);
  });

  testWidgets('a long video is sent in parts', (tester) async {
    final app = await pumpAyahVideo(
      tester,
      range: const AyahRange(AyahRef(13, 12), AyahRef(13, 20)),
    );
    final split = find.byKey(const ValueKey('videoSplit'));
    await app.until(() => split.evaluate().isNotEmpty);
    await tester.tap(split);
    await app.settle(6);
    await tester.tap(find.byKey(const ValueKey('videoPart-15')));
    await app.settle(3);
    await tester.tap(find.byKey(const ValueKey('videoSplitShare')));
    // Each part is drawn and made in turn.
    for (var i = 0; i < 5 && app.sharer.videos.isEmpty; i++) {
      await app.until(() => app.sharer.videos.isNotEmpty);
    }
    expect(app.sharer.videos.length, greaterThan(1));
    expect(app.exporter.jobs.length, app.sharer.videos.length);
    for (final job in app.exporter.jobs) {
      expect(job.totalMs, lessThanOrEqualTo(15000));
    }
    expect(tester.takeException(), isNull);
  });
}
