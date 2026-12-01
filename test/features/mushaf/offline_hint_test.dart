import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/hints/hints.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/features/mushaf/application/mushaf_packs.dart';
import 'package:mre_quran/features/mushaf/application/reading_position_provider.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/data/svg_page_store.dart';
import 'package:mre_quran/features/mushaf/presentation/offline_hint.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/fake_pack_downloader.dart';
import '../../helpers/memory_reading_position_repository.dart';
import '../../helpers/memory_settings_repository.dart';
import '../../helpers/svg_page_fixtures.dart';

/// No hint turned off: the offline hint may come.
class _AllHints implements HintsRepository {
  @override
  Future<Set<AppHint>> dismissed() async => const {};

  @override
  Future<void> dismiss(AppHint hint) async {}
}

void main() {
  const title = 'المصحف يحتاج الإنترنت أول مرة فقط';

  late Directory root;
  late FakePageServer server;

  setUp(() {
    root = Directory.systemTemp.createTempSync('offline_hint');
    server = FakePageServer();
  });
  tearDown(() => root.deleteSync(recursive: true));

  /// Opens the reader's hint watcher on page 2 of [edition], read printed,
  /// with no page on the device.
  Future<void> pump(WidgetTester tester, MushafEdition edition) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hintsRepositoryProvider.overrideWithValue(_AllHints()),
          packDownloaderProvider.overrideWithValue(FakePackDownloader()),
          readingPositionRepositoryProvider.overrideWithValue(
            MemoryReadingPositionRepository()..page = 2,
          ),
          settingsRepositoryProvider.overrideWithValue(
            MemorySettingsRepository()
              ..settings = AppSettings(
                localeCode: 'ar',
                readerMode: ReaderMode.printed,
                mushafEdition: edition,
              ),
          ),
          svgManifestProvider.overrideWith(
            (ref, edition) async => fixtureManifest(),
          ),
          svgPageStoreProvider.overrideWith(
            (ref, edition) => SvgPageStore(
              root: () async => root,
              manifest: () async => fixtureManifest(),
              fetch: server.fetch,
            ),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: Scaffold(body: OfflineMushafHint()),
        ),
      ),
    );
  }

  /// File work runs in real time: lets the hint's check run its course,
  /// stopping early once the sheet shows.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 100 && find.text(title).evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  final warsh = MushafEditions.all.firstWhere(
    (edition) => !edition.matchesAppText,
  );

  testWidgets('online, a page that comes down brings no offline sheet', (
    tester,
  ) async {
    await pump(tester, warsh);
    await settle(tester);
    // The page was downloaded: the internet is there.
    expect(
      server.requests.map((uri) => uri.pathSegments.last),
      containsAll(['002.svg', '002.json']),
    );
    expect(find.text(title), findsNothing);
  });

  testWidgets('offline, a page that cannot come down brings the sheet', (
    tester,
  ) async {
    server.offline = true;
    await pump(tester, warsh);
    await settle(tester);
    expect(find.text(title), findsOneWidget);
  });

  testWidgets('a server that answers with a bad file is not offline', (
    tester,
  ) async {
    server.tamper = true;
    await pump(tester, warsh);
    await settle(tester);
    expect(server.requests, isNotEmpty);
    expect(find.text(title), findsNothing);
  });

  testWidgets('offline in Hafs, the text fallback speaks, not the sheet', (
    tester,
  ) async {
    server.offline = true;
    await pump(tester, MushafEditions.hafs);
    await settle(tester);
    expect(find.text(title), findsNothing);
  });
}
