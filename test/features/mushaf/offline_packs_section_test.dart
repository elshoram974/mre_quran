import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/network/network_status.dart';
import 'package:mre_quran/core/widgets/app_progress_ring.dart';
import 'package:mre_quran/features/mushaf/application/mushaf_packs.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/application/saved_pages_provider.dart';
import 'package:mre_quran/features/mushaf/data/watched_page_store.dart';
import 'package:mre_quran/features/mushaf/presentation/offline_packs_section.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/fake_pack_downloader.dart';
import '../../helpers/memory_settings_repository.dart';
import '../../helpers/svg_page_fixtures.dart';

void main() {
  late Directory root;
  late FakePackDownloader downloader;
  late MemorySettingsRepository settings;

  setUp(() {
    root = Directory.systemTemp.createTempSync('offline_section');
    downloader = FakePackDownloader();
    settings = MemorySettingsRepository();
  });
  tearDown(() => root.deleteSync(recursive: true));

  /// File work runs in real time and one step at a time; pump until [done].
  Future<void> until(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 1500 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  /// Waits until the pack's state has loaded.
  Future<void> settle(WidgetTester tester) => until(
    tester,
    () =>
        find.byType(FilledButton).evaluate().isNotEmpty ||
        find.byType(TextButton).evaluate().isNotEmpty,
  );

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('ar'),
    Brightness brightness = Brightness.light,
    double textScale = 1,
    Size size = const Size(390, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          packDownloaderProvider.overrideWithValue(downloader),
          settingsRepositoryProvider.overrideWithValue(settings),
          svgManifestProvider.overrideWith(
            (ref, edition) async => fixtureManifest(),
          ),
          serverAnswersProvider.overrideWithValue((_) async => true),
          svgPageStoreProvider.overrideWith(
            // Each reading has its own folder; only Hafs has files in these
            // tests.
            (ref, edition) => WatchedPageStore(
              root: () async => edition == MushafEditions.hafs
                  ? root
                  : Directory('${root.path}/${edition.id}'),
              manifest: () async => fixtureManifest(),
              fetch: (_) async => throw StateError('no network in this test'),
              fetchRange: FakePageServer().fetchRange,
            ),
          ),
        ],
        child: MaterialApp(
          locale: locale,
          theme: ThemeData(brightness: brightness),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const Scaffold(
            body: SingleChildScrollView(child: OfflinePacksSection()),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  /// [finder] inside the tile of the Hafs reading.
  Finder inHafs(Finder finder) => find.descendant(
    of: find.byWidgetPredicate(
      (widget) => widget is PackTile && widget.edition == MushafEditions.hafs,
    ),
    matching: finder,
  );

  testWidgets('lists every reading with its size, in Arabic', (tester) async {
    await pump(tester);
    expect(find.text('المصحف دون اتصال'), findsOneWidget);
    for (final name in [
      'حفص عن عاصم',
      'شعبة عن عاصم',
      'ورش عن نافع',
      'قالون عن نافع',
      'الدوري عن أبي عمرو',
    ]) {
      await tester.scrollUntilVisible(find.text(name), 200);
      expect(find.text(name), findsOneWidget);
    }
    expect(find.byType(PackTile, skipOffstage: false), findsNWidgets(5));
    await tester.scrollUntilVisible(find.text('حفص عن عاصم'), -200);
    expect(inHafs(find.text('غير محمّل · نحو ٣ ميجابايت')), findsOneWidget);
    expect(inHafs(find.text('تحميل')), findsOneWidget);
  });

  testWidgets('a tap on a reading makes it the one the reader shows', (
    tester,
  ) async {
    await pump(tester);
    // Hafs to begin with.
    expect(inHafs(find.text('تُقرأ الآن')), findsOneWidget);
    await tester.scrollUntilVisible(find.text('ورش عن نافع'), 200);
    await tester.tap(find.text('ورش عن نافع'));
    await settle(tester);
    expect(settings.settings.mushafEdition, MushafEditions.warsh);
    expect(find.text('تُقرأ الآن', skipOffstage: false), findsOneWidget);
    expect(inHafs(find.text('تُقرأ الآن', skipOffstage: false)), findsNothing);
  });

  testWidgets('download asks first, then starts one notified download', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(inHafs(find.text('تحميل')));
    await tester.pumpAndSettle();
    expect(find.text('تحميل حفص عن عاصم؟'), findsOneWidget);
    expect(downloader.enqueued, isEmpty, reason: 'nothing before the answer');
    await tester.tap(find.widgetWithText(FilledButton, 'تحميل').last);
    await until(tester, () => downloader.enqueued.isNotEmpty);
    expect(
      downloader.enqueued[MushafPack.groupOf(MushafEditions.hafs)],
      hasLength(2),
    );
    expect(
      downloader.texts[MushafPack.groupOf(MushafEditions.hafs)]!.runningTitle,
      'جارٍ تحميل حفص عن عاصم',
    );
    expect(find.textContaining('جارٍ التحميل · ٠٪'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byTooltip('إيقاف مؤقت'), findsOneWidget);
    expect(find.byTooltip('إلغاء'), findsOneWidget);
  });

  /// Starts the Hafs download through the sheet.
  Future<void> startDownload(
    WidgetTester tester, {
    String label = 'تحميل',
  }) async {
    await tester.tap(inHafs(find.text(label)));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, label).last);
    await until(tester, () => downloader.enqueued.isNotEmpty);
  }

  final hafsGroup = MushafPack.groupOf(MushafEditions.hafs);

  testWidgets('pause keeps the pages and resume carries on', (tester) async {
    await pump(tester);
    await startDownload(tester);
    await tester.tap(find.byTooltip('إيقاف مؤقت'));
    await until(tester, () => find.text('متابعة').evaluate().isNotEmpty);
    expect(downloader.cancelled, [hafsGroup]);
    expect(find.textContaining('متوقف مؤقتًا'), findsOneWidget);
    expect(find.byTooltip('حذف'), findsOneWidget);
    downloader.enqueued.clear();
    await tester.tap(find.text('متابعة'));
    await until(tester, () => downloader.enqueued.isNotEmpty);
    expect(find.byTooltip('إيقاف مؤقت'), findsOneWidget);
    expect(downloader.notificationRequests, 2);
  });

  testWidgets('cancel confirms what is kept, then stops', (tester) async {
    await pump(tester);
    await startDownload(tester);
    await tester.tap(find.byTooltip('إلغاء'));
    await tester.pumpAndSettle();
    expect(find.text('إيقاف تحميل حفص عن عاصم؟'), findsOneWidget);
    expect(find.textContaining('تبقى محفوظة'), findsOneWidget);
    // Keeping the download changes nothing.
    await tester.tap(find.text('متابعة التحميل'));
    await tester.pumpAndSettle();
    expect(downloader.cancelled, isEmpty);
    await tester.tap(find.byTooltip('إلغاء'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إيقاف التحميل'));
    await until(tester, () => downloader.cancelled.isNotEmpty);
    expect(downloader.cancelled, [hafsGroup]);
    await until(tester, () => inHafs(find.text('تحميل')).evaluate().isNotEmpty);
    expect(inHafs(find.text('تحميل')), findsOneWidget);
  });

  testWidgets('the question whether to stop goes with the download it asks '
      'about', (tester) async {
    await pump(tester);
    await startDownload(tester);
    await tester.tap(find.byTooltip('إلغاء'));
    await tester.pumpAndSettle();
    expect(find.text('إيقاف تحميل حفص عن عاصم؟'), findsOneWidget);
    // It ends while the question stands.
    downloader.stopFromNotification(hafsGroup);
    await until(
      tester,
      () => find.text('إيقاف تحميل حفص عن عاصم؟').evaluate().isEmpty,
    );
    expect(find.text('إيقاف تحميل حفص عن عاصم؟'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed download offers a retry', (tester) async {
    await pump(tester);
    await startDownload(tester);
    for (final part in downloader.enqueued[hafsGroup]!) {
      downloader.finish(hafsGroup, part.path, ok: false);
    }
    await until(
      tester,
      () => find.textContaining('توقف التحميل').evaluate().isNotEmpty,
    );
    downloader.enqueued.clear();
    await tester.tap(find.text('إعادة المحاولة'));
    await until(tester, () => downloader.enqueued.isNotEmpty);
    expect(find.byTooltip('إيقاف مؤقت'), findsOneWidget);
  });

  testWidgets('controls keep 48 dp targets, in English and large text', (
    tester,
  ) async {
    await pump(
      tester,
      locale: const Locale('en'),
      textScale: 2,
      size: const Size(390, 4000),
    );
    await startDownload(tester, label: 'Download');
    for (final tooltip in ['Pause', 'Cancel']) {
      final size = tester.getSize(find.byTooltip(tooltip));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
    expect(tester.takeException(), isNull);
  });

  /// Puts the pack's archives on the device, as the system downloader
  /// writes them; the section installs them when it opens.
  void putFiles() {
    for (final extension in ['svg', 'json']) {
      File('${root.path}/mushaf/svg/hafs-kfqc/pack/hafs-kfqc-$extension.zip')
        ..createSync(recursive: true)
        ..writeAsBytesSync(fixtureArchive(extension));
    }
  }

  /// Waits for the archives on the device to be checked and unpacked.
  Future<void> installed(WidgetTester tester) => until(
    tester,
    () => find.textContaining('جاهز دون اتصال').evaluate().isNotEmpty,
  );

  testWidgets('the ring, the bar and the percent show one figure, through '
      'the download and the unpacking', (tester) async {
    await pump(tester);
    await startDownload(tester);
    double bar() => tester
        .widget<LinearProgressIndicator>(
          inHafs(find.byType(LinearProgressIndicator)),
        )
        .value!;
    double ring() => tester
        .widget<AppProgressRing>(inHafs(find.byType(AppProgressRing)))
        .value;
    final parts = downloader.enqueued[hafsGroup]!;
    for (final part in parts) {
      downloader.move(hafsGroup, part.path, 1);
    }
    await until(
      tester,
      () => inHafs(find.textContaining('٥٠٪')).evaluate().isNotEmpty,
    );
    // Every byte is here, no page kept yet: half way.
    expect(bar(), 0.5);
    expect(ring(), 0.5);
    expect(inHafs(find.textContaining('جارٍ التحميل · ٥٠٪')), findsOneWidget);
    // The last part ends: only the unpacking is left, with nothing to pause.
    putFiles();
    for (final part in parts) {
      downloader.finish(hafsGroup, part.path);
    }
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(inHafs(find.textContaining('جارٍ تجهيز الصفحات')), findsOneWidget);
    expect(find.byTooltip('إيقاف مؤقت'), findsNothing);
    expect(bar(), 0.5);
    expect(ring(), 0.5);
    await installed(tester);
    expect(ring(), 1);
  });

  testWidgets('a finished download shows ready and its size on the device', (
    tester,
  ) async {
    putFiles();
    await pump(tester);
    await installed(tester);
    expect(find.textContaining('جاهز دون اتصال'), findsOneWidget);
    expect(find.textContaining('على الجهاز'), findsOneWidget);
    expect(find.textContaining('وليست في الذاكرة المؤقتة'), findsOneWidget);
  });

  testWidgets('deleting is strict: warning, ticked box, then it goes', (
    tester,
  ) async {
    putFiles();
    await pump(tester);
    await installed(tester);
    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();
    expect(find.text('حذف حفص عن عاصم من هذا الجهاز؟'), findsOneWidget);
    expect(find.textContaining('٦ ملف'), findsOneWidget);
    expect(find.textContaining('نهائيًا'), findsOneWidget);
    final delete = find.widgetWithText(FilledButton, 'حذف نهائي');
    // Not before the box is ticked.
    expect(tester.widget<FilledButton>(delete).onPressed, isNull);
    await tester.tap(delete, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('حذف نهائي'), findsOneWidget, reason: 'still asking');
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(delete).onPressed, isNotNull);
    await tester.tap(delete);
    await until(
      tester,
      () => find.textContaining('جاهز دون اتصال').evaluate().isEmpty,
    );
    expect(inHafs(find.text('تحميل')), findsOneWidget);
    expect(
      Directory('${root.path}/mushaf/svg/hafs-kfqc').existsSync(),
      isFalse,
    );
  });

  testWidgets('cancelling the warning deletes nothing', (tester) async {
    putFiles();
    await pump(tester);
    await installed(tester);
    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(find.textContaining('جاهز دون اتصال'), findsOneWidget);
    expect(Directory('${root.path}/mushaf/svg/hafs-kfqc').existsSync(), isTrue);
  });

  testWidgets('a partial download can be deleted to free space too', (
    tester,
  ) async {
    // One page read earlier is already on the device, as the store keeps it.
    for (final (name, content) in [
      ('001.svg', fixtureSvg),
      ('001.json', fixtureJson),
    ]) {
      File('${root.path}/mushaf/svg/hafs-kfqc/$name.gz')
        ..createSync(recursive: true)
        ..writeAsBytesSync(gzip.encode(utf8.encode(content)));
    }
    await pump(tester);
    await until(tester, () => find.byTooltip('حذف').evaluate().isNotEmpty);
    expect(find.byTooltip('حذف'), findsOneWidget);
    expect(find.text('متابعة'), findsOneWidget);
    // Told in pages, with the room they take.
    await until(
      tester,
      () =>
          inHafs(find.text('صفحة واحدة من ٣ على هاتفك · ١ ميجابايت'))
              .evaluate()
              .isNotEmpty,
    );
    expect(
      inHafs(find.text('صفحة واحدة من ٣ على هاتفك · ١ ميجابايت')),
      findsOneWidget,
    );
    // Deleting asks as strictly as for a whole reading, and empties the
    // record of what is on the phone.
    await tester.tap(find.byTooltip('حذف'));
    await tester.pumpAndSettle();
    expect(find.text('حذف حفص عن عاصم من هذا الجهاز؟'), findsOneWidget);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'حذف نهائي'));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OfflinePacksSection)),
    );
    await until(
      tester,
      () =>
          (container
                  .read(savedPagesProvider(MushafEditions.hafs))
                  .value
                  ?.isEmpty ??
              false) &&
          inHafs(find.text('تحميل')).evaluate().isNotEmpty,
    );
    expect(inHafs(find.text('تحميل')), findsOneWidget);
    expect(
      File('${root.path}/mushaf/svg/hafs-kfqc/001.svg.gz').existsSync(),
      isFalse,
    );
  });

  testWidgets('coming back to the app collects what finished meanwhile', (
    tester,
  ) async {
    await pump(tester);
    final before = downloader.resumes;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    putFiles();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await until(
      tester,
      () => find.textContaining('جاهز دون اتصال').evaluate().isNotEmpty,
    );
    expect(downloader.resumes, greaterThan(before));
    expect(find.textContaining('جاهز دون اتصال'), findsOneWidget);
  });

  for (final (name, locale, brightness, scale, size) in [
    (
      'English',
      const Locale('en'),
      Brightness.light,
      1.0,
      const Size(390, 900),
    ),
    (
      'dark, large text',
      const Locale('ar'),
      Brightness.dark,
      2.0,
      const Size(320, 900),
    ),
    (
      'expanded',
      const Locale('ar'),
      Brightness.light,
      1.0,
      const Size(1000, 900),
    ),
  ]) {
    testWidgets('lays out without overflow: $name', (tester) async {
      await pump(
        tester,
        locale: locale,
        brightness: brightness,
        textScale: scale,
        size: size,
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(OfflinePacksSection), findsOneWidget);
    });
  }
}
