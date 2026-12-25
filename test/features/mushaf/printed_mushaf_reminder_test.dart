import 'dart:io';

import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/hints/hints.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/network/network_status.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/app_dialog.dart';
import 'package:mre_quran/features/mushaf/application/mushaf_packs.dart';
import 'package:mre_quran/features/mushaf/application/printed_fallback.dart';
import 'package:mre_quran/features/mushaf/application/printed_reminder_provider.dart';
import 'package:mre_quran/features/mushaf/application/reading_position_provider.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/data/pack_downloader.dart';
import 'package:mre_quran/features/mushaf/data/svg_page_store.dart';
import 'package:mre_quran/features/mushaf/domain/printed_reminder.dart';
import 'package:mre_quran/features/mushaf/presentation/printed_mushaf_reminder.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/features/startup/application/startup_providers.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/fake_pack_downloader.dart';
import '../../helpers/memory_printed_reminder_repository.dart';
import '../../helpers/memory_reading_position_repository.dart';
import '../../helpers/memory_settings_repository.dart';
import '../../helpers/svg_page_fixtures.dart';

class _Hints implements HintsRepository {
  _Hints(this.off);

  final Set<AppHint> off;

  @override
  Future<Set<AppHint>> dismissed() async => off;

  @override
  Future<void> dismiss(AppHint hint) async {}

  @override
  Future<DateTime?> shownAt(AppHint hint) async => null;

  @override
  Future<void> markShown(AppHint hint, DateTime at) async {}
}

class _Painted extends ReaderPainted {
  @override
  bool build() => true;
}

void main() {
  const title = 'المصحف المطبوع يُحفظ صفحة بصفحة';
  const warning = 'دون التنزيل لن يعمل المصحف كله';
  const noInternet = 'لا يوجد إنترنت الآن';
  const introduced = PrintedReminderMemory(introduced: true);

  late Directory root;
  late FakePageServer server;
  late FakePackDownloader downloader;
  late MemoryPrintedReminderRepository memory;
  late MemorySettingsRepository settings;

  setUp(() {
    root = Directory.systemTemp.createTempSync('printed_reminder');
    server = FakePageServer();
    downloader = FakePackDownloader();
    memory = MemoryPrintedReminderRepository();
    settings = MemorySettingsRepository();
  });
  tearDown(() => root.deleteSync(recursive: true));

  final warsh = MushafEditions.all.firstWhere(
    (edition) => !edition.matchesAppText,
  );
  final hafsGroup = MushafPack.groupOf(MushafEditions.hafs);

  /// Opens the reader's watcher on page 2, with no page on the device.
  Future<ProviderContainer> pump(
    WidgetTester tester, {
    MushafEdition edition = MushafEditions.hafs,
    ReaderMode mode = ReaderMode.printed,
    bool textUntilOnline = false,
    Set<AppHint> off = const {},
    Locale locale = const Locale('ar'),
    ThemeData? theme,
    double textScale = 1,
  }) async {
    settings.settings = AppSettings(
      localeCode: locale.languageCode,
      readerMode: mode,
      textUntilOnline: textUntilOnline,
      mushafEdition: edition,
    );
    final container = ProviderContainer(
      overrides: [
        hintsRepositoryProvider.overrideWithValue(_Hints(off)),
        printedReminderRepositoryProvider.overrideWithValue(memory),
        networkKindProvider.overrideWithValue(
          () async => server.offline ? NetworkKind.offline : NetworkKind.wifi,
        ),
        readerPaintedProvider.overrideWith(_Painted.new),
        packDownloaderProvider.overrideWithValue(downloader),
        readingPositionRepositoryProvider.overrideWithValue(
          MemoryReadingPositionRepository()..page = 2,
        ),
        settingsRepositoryProvider.overrideWithValue(settings),
        svgManifestProvider.overrideWith(
          (ref, edition) async => fixtureManifest(),
        ),
        serverAnswersProvider.overrideWithValue((_) async => !server.offline),
        svgPageStoreProvider.overrideWith(
          (ref, edition) => SvgPageStore(
            root: () async => root,
            manifest: () async => fixtureManifest(),
            fetch: server.fetch,
            fetchRange: server.fetchRange,
            index: fixtureIndex,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: locale,
          theme: theme,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const Scaffold(body: PrintedMushafReminder()),
        ),
      ),
    );
    return container;
  }

  /// File work runs in real time: lets the watcher run its course. With
  /// [done] it waits for that, as long as a loaded machine may need; without,
  /// long enough to show that nothing comes.
  Future<void> settle(WidgetTester tester, [bool Function()? done]) async {
    final rounds = done == null ? 60 : 500;
    for (var i = 0; i < rounds && !(done?.call() ?? false); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  bool shown() => find.text(title).evaluate().isNotEmpty;

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('the first opening offers the download, difference in bold', (
    tester,
  ) async {
    await pump(tester);
    await settle(tester, shown);
    expect(find.text(title), findsOneWidget);
    expect(find.textContaining(noInternet), findsNothing);
    final difference = tester.widget<Text>(
      find.textContaining('مثل المصحف الحقيقي'),
    );
    expect(difference.style?.fontWeight, FontWeight.w700);
    expect(memory.memory, introduced);
  });

  testWidgets('a later opening online brings nothing', (tester) async {
    memory.memory = introduced;
    await pump(tester);
    await settle(tester);
    expect(find.text(title), findsNothing);
  });

  testWidgets('download starts the reading\'s download, with no warning', (
    tester,
  ) async {
    await pump(tester);
    await settle(tester, shown);
    await tap(tester, 'تنزيل الرواية');
    await settle(tester, () => downloader.enqueued.isNotEmpty);
    expect(downloader.enqueued.keys, [hafsGroup]);
    expect(find.text(warning), findsNothing);
  });

  testWidgets('putting the sheet away warns; continuing downloads nothing', (
    tester,
  ) async {
    await pump(tester);
    await settle(tester, shown);
    await tap(tester, 'لاحقًا');
    expect(find.text(warning), findsOneWidget);
    await tap(tester, 'المتابعة دون تنزيل');
    await settle(tester);
    expect(find.text(warning), findsNothing);
    expect(downloader.enqueued, isEmpty);
  });

  testWidgets('back on the sheet warns, and the warning can download', (
    tester,
  ) async {
    await pump(tester);
    await settle(tester, shown);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(warning), findsOneWidget);
    await tap(tester, 'تنزيل الرواية');
    await settle(tester, () => downloader.enqueued.isNotEmpty);
    expect(downloader.enqueued.keys, [hafsGroup]);
  });

  testWidgets('text standing in offline offers, and again once back', (
    tester,
  ) async {
    memory.memory = introduced;
    server.offline = true;
    final container = await pump(
      tester,
      mode: ReaderMode.text,
      textUntilOnline: true,
    );
    await settle(tester, shown);
    expect(find.textContaining(noInternet), findsOneWidget);
    await tap(tester, 'لاحقًا');
    await tap(tester, 'المتابعة دون تنزيل');
    expect(memory.memory.outage, isTrue);

    server.offline = false;
    await tester.runAsync(
      () => container.read(printedFallbackProvider.notifier).retry(2),
    );
    await settle(tester, shown);
    expect(find.text(title), findsOneWidget);
    expect(find.textContaining(noInternet), findsNothing);
    expect(memory.memory.outage, isFalse);
  });

  testWidgets('the internet cut while reading brings the offer', (
    tester,
  ) async {
    memory.memory = introduced;
    final container = await pump(tester);
    await settle(tester);
    expect(find.text(title), findsNothing);
    server.offline = true;
    await container.read(printedFallbackProvider.notifier).offline();
    await settle(tester, shown);
    expect(find.text(title), findsOneWidget);
  });

  testWidgets('the next opening with the internet back offers again', (
    tester,
  ) async {
    memory.memory = introduced.copyWith(outage: true);
    await pump(tester);
    await settle(tester, shown);
    expect(find.text(title), findsOneWidget);
    expect(memory.memory.outage, isFalse);
  });

  testWidgets('the third opening on the typeset text offers', (tester) async {
    memory.memory = introduced.copyWith(textOpens: 2);
    await pump(tester, mode: ReaderMode.text);
    await settle(tester, shown);
    expect(find.text(title), findsOneWidget);
    await tap(tester, 'تنزيل الرواية');
    // The printed Mushaf was asked for: it comes back on screen.
    await settle(
      tester,
      () => settings.settings.readerMode == ReaderMode.printed,
    );
    expect(settings.settings.readerMode, ReaderMode.printed);
  });

  testWidgets('a download already on its way brings nothing', (tester) async {
    downloader.running[hafsGroup] = ['svg/hafs-kfqc/parts/a'];
    // Its request is kept, as the app keeps it before the parts are handed over.
    File('${root.path}/mushaf/svg/hafs-kfqc/wanted.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{"request": "1"}');
    await pump(tester);
    await settle(tester);
    expect(find.text(title), findsNothing);
  });

  testWidgets('"do not remind me" stops both the sheet and the warning', (
    tester,
  ) async {
    await pump(tester, off: {AppHint.printedMushaf});
    await settle(tester);
    expect(find.text(title), findsNothing);
    expect(find.text(warning), findsNothing);
  });

  testWidgets('another reading, offline, offers when its page cannot come', (
    tester,
  ) async {
    memory.memory = introduced;
    server.offline = true;
    await pump(tester, edition: warsh);
    await settle(tester, shown);
    expect(find.text(title), findsOneWidget);
    await tap(tester, 'لاحقًا');
    expect(find.textContaining('حتى يعود الإنترنت'), findsOneWidget);
  });

  testWidgets('a server that answers with a bad file is not offline', (
    tester,
  ) async {
    memory.memory = introduced;
    server.tamper = true;
    await pump(tester, edition: warsh);
    await settle(tester);
    expect(server.requests, isNotEmpty);
    expect(find.text(title), findsNothing);
  });

  testWidgets('English, dark, large text on a small phone lays out', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(
      tester,
      locale: const Locale('en'),
      theme: AppTheme.dark,
      textScale: 2,
    );
    const english = 'The printed Mushaf is saved page by page';
    await settle(tester, () => find.text(english).evaluate().isNotEmpty);
    await tap(tester, 'Later');
    expect(
      find.text('Without the download, not all of it works offline'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('text left over from the last run is offered only once', (
    tester,
  ) async {
    memory.memory = introduced.copyWith(outage: true);
    final container = await pump(
      tester,
      mode: ReaderMode.text,
      textUntilOnline: true,
    );
    await settle(tester, shown);
    await tap(tester, 'لاحقًا');
    await tap(tester, 'المتابعة دون تنزيل');

    // The internet was there all along: the printed pages come back.
    await tester.runAsync(
      () => container.read(printedFallbackProvider.notifier).retry(2),
    );
    await container.read(readingPositionProvider.notifier).setPage(3);
    await settle(tester);
    expect(find.text(title), findsNothing);
  });

  testWidgets('download without the internet is kept until there is one', (
    tester,
  ) async {
    server.offline = true;
    // The typeset text chosen by hand, a third time.
    memory.memory = introduced.copyWith(textOpens: 2);
    await pump(tester, mode: ReaderMode.text);
    await settle(tester, shown);
    await tap(tester, 'تنزيل الرواية');
    final queued = find.textContaining('طلبك محفوظ');
    await settle(
      tester,
      () => queued.evaluate().isNotEmpty && settings.settings.textUntilOnline,
    );
    expect(queued, findsOneWidget);
    expect(find.textContaining('تعذّر بدء التحميل'), findsNothing);
    expect(downloader.enqueued.keys, [hafsGroup]);
    // The printed pages show once they can be had.
    expect(settings.settings.textUntilOnline, isTrue);
  });

  testWidgets('a download already asked for is not offered again', (
    tester,
  ) async {
    server.offline = true;
    final container = await pump(tester);
    await tester.runAsync(
      () => container
          .read(svgPageStoreProvider(MushafEditions.hafs))
          .setWanted(
            const PackNotificationText(
              runningTitle: 'r',
              runningBody: 'b',
              completeTitle: 'c',
              completeBody: 'd',
              errorTitle: 'e',
              errorBody: 'f',
            ),
          ),
    );
    await settle(tester);
    expect(find.text(title), findsNothing);
  });

  testWidgets('on iOS the warning is the app\'s glass dialog, and downloads', (
    tester,
  ) async {
    await pump(
      tester,
      theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
    );
    await settle(tester, shown);
    await tap(tester, 'لاحقًا');
    expect(
      find.ancestor(
        of: find.byType(AppDialogPanel),
        matching: find.byType(GlassContainer),
      ),
      findsOneWidget,
    );
    await tap(tester, 'تنزيل الرواية');
    await settle(tester, () => downloader.enqueued.isNotEmpty);
    expect(downloader.enqueued.keys, [hafsGroup]);
  });

  for (final size in const [Size(700, 1000), Size(1280, 800)]) {
    testWidgets('on a ${size.width.round()} wide window both lay out', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester, theme: AppTheme.light);
      await settle(tester, shown);
      await tap(tester, 'لاحقًا');
      expect(find.text(warning), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
