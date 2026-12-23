import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/downloads/checked_downloads.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/quran_text/application/tafsir_books_provider.dart';
import 'package:mre_quran/features/quran_text/data/tafsir_book_store.dart';
import 'package:mre_quran/features/quran_text/domain/tafsir_book.dart';
import 'package:mre_quran/features/quran_text/presentation/tafsir_downloads_page.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/memory_settings_repository.dart';

/// Keeps what is downloaded in memory; [offline] stands for no internet.
class _Store extends TafsirBookStore {
  final Map<String, Set<int>> have = {};
  bool offline = false;

  @override
  Future<Set<int>> kept(TafsirBook book) async => {...?have[book.id]};

  @override
  Future<Set<int>> fetching(TafsirBook book) async => {};

  @override
  Future<void> downloadBook(
    TafsirBook book,
    List<int> surahs, {
    required DownloadNotice notice,
    required void Function(int surah) onSaved,
    required Future<void> stopped,
  }) async {
    if (offline) {
      throw const TafsirDownloadException('gone', unreachable: true);
    }
    for (final surah in surahs) {
      (have[book.id] ??= {}).add(surah);
      onSaved(surah);
    }
  }

  @override
  Future<void> delete(TafsirBook book) async => have.remove(book.id);
}

TafsirBook _book(String id, String title) => TafsirBook(
  id: id,
  title: title,
  author: 'ت 310هـ',
  edition: 'طبعة',
  version: '2026-08-10',
  files: List.filled(114, (bytes: 60000, sha256: '0' * 64)),
);

Future<void> _pump(
  WidgetTester tester,
  _Store store, {
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
        tafsirBookStoreProvider.overrideWithValue(store),
        tafsirBooksProvider.overrideWith(
          (ref) async => [
            _book('tabari', 'جامع البيان في تأويل آي القرآن'),
            _book('jalalayn', 'تفسير الجلالين'),
          ],
        ),
      ],
      child: MaterialApp(
        theme: theme ?? AppTheme.light,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const TafsirDownloadsPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('each tafsir is downloaded and deleted on its own', (
    tester,
  ) async {
    final store = _Store();
    await _pump(tester, store);
    expect(find.text('الطبري'), findsOneWidget);
    expect(find.text('الجلالين'), findsOneWidget);
    expect(find.text('تحميل'), findsNWidgets(2));

    await tester.tap(find.text('تحميل').first);
    await tester.pumpAndSettle();
    expect(store.have['tabari'], hasLength(114));
    expect(store.have['jalalayn'], isNull);
    expect(find.textContaining('جاهز دون اتصال'), findsOneWidget);
    expect(find.text('تحميل'), findsOneWidget);

    await tester.tap(find.byTooltip('حذف'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف').last);
    await tester.pumpAndSettle();
    expect(store.have['tabari'], isNull);
    expect(find.text('تحميل'), findsNWidgets(2));
  });

  testWidgets('offline, it says so and offers to carry on', (tester) async {
    final store = _Store()..offline = true;
    await _pump(tester, store);
    await tester.tap(find.text('تحميل').first);
    await tester.pumpAndSettle();
    expect(find.text('لا يوجد إنترنت. ما نزل محفوظ.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (name, locale, theme, size, scale) in [
    ('English', const Locale('en'), null, const Size(390, 844), 1.0),
    (
      'Arabic, dark, large text',
      const Locale('ar'),
      AppTheme.dark,
      const Size(320, 640),
      2.0,
    ),
    ('expanded', const Locale('ar'), null, const Size(1200, 900), 1.0),
  ]) {
    testWidgets('lays out without error: $name', (tester) async {
      final store = _Store()..have['tabari'] = {1, 2, 3};
      await _pump(
        tester,
        store,
        locale: locale,
        theme: theme,
        size: size,
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
