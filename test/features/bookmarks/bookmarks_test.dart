import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_shimmer.dart';
import 'package:mre_quran/features/bookmarks/application/bookmarks_provider.dart';
import 'package:mre_quran/features/bookmarks/domain/bookmark.dart';
import 'package:mre_quran/features/bookmarks/presentation/bookmarks_list.dart';
import 'package:mre_quran/features/mushaf/application/reading_position_provider.dart';
import 'package:mre_quran/features/mushaf/presentation/ayah_actions_sheet.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_texts.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/fake_quran_metadata_source.dart';
import '../../helpers/fake_quran_text_source.dart';
import '../../helpers/memory_bookmarks_repository.dart';
import '../../helpers/memory_reading_position_repository.dart';

ProviderContainer _container(MemoryBookmarksRepository repo) {
  final container = ProviderContainer(
    overrides: [
      bookmarksRepositoryProvider.overrideWithValue(repo),
      quranMetadataSourceProvider.overrideWithValue(FakeQuranMetadataSource()),
      quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
      readingPositionRepositoryProvider.overrideWithValue(
        MemoryReadingPositionRepository(),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('BookmarksNotifier', () {
    test('toggle adds, then removes, and saves each change', () async {
      final repo = MemoryBookmarksRepository();
      final container = _container(repo);
      await container.read(bookmarksProvider.future);
      final notifier = container.read(bookmarksProvider.notifier);

      await notifier.toggle(const AyahRef(2, 255));
      expect(container.read(bookmarkedRefsProvider), {const AyahRef(2, 255)});
      expect(repo.items, hasLength(1));

      await notifier.toggle(const AyahRef(2, 255));
      expect(container.read(bookmarkedRefsProvider), isEmpty);
      expect(repo.items, isEmpty);
    });

    test(
      'shows the change before saving finishes and rolls back on failure',
      () async {
        final repo = MemoryBookmarksRepository()..fail = true;
        final container = _container(repo);
        await container.read(bookmarksProvider.future);
        await container
            .read(bookmarksProvider.notifier)
            .toggle(const AyahRef(1, 1));
        expect(container.read(bookmarkedRefsProvider), isEmpty);
      },
    );
  });

  test('a removed bookmark is restored with the time it was made, in '
      'order', () async {
    final first = Bookmark(
      ref: const AyahRef(1, 1),
      createdAt: DateTime.utc(2026, 1),
    );
    final second = Bookmark(
      ref: const AyahRef(2, 255),
      createdAt: DateTime.utc(2026, 2),
    );
    final third = Bookmark(
      ref: const AyahRef(3, 1),
      createdAt: DateTime.utc(2026, 3),
    );
    final repo = MemoryBookmarksRepository()..items = [first, second, third];
    final container = _container(repo);
    await container.read(bookmarksProvider.future);
    final notifier = container.read(bookmarksProvider.notifier);
    await notifier.remove(second.ref);
    expect(repo.items, [first, third]);
    await notifier.restore(second);
    expect(repo.items, [first, second, third]);
    expect(repo.items[1].createdAt, DateTime.utc(2026, 2));
    // Restoring twice adds nothing.
    await notifier.restore(second);
    expect(repo.items, hasLength(3));
  });

  group('Bookmark', () {
    test('round-trips and ignores unreadable data', () {
      final bookmark = Bookmark(
        ref: const AyahRef(36, 1),
        createdAt: DateTime.utc(2026, 10, 5),
      );
      final back = Bookmark.tryFromJson(bookmark.toJson());
      expect(back?.ref, bookmark.ref);
      expect(back?.createdAt, bookmark.createdAt);
      expect(Bookmark.tryFromJson('nope'), isNull);
      expect(Bookmark.tryFromJson({'s': 'x'}), isNull);
    });
  });

  testWidgets('the bookmarks, whose number is not known before they are '
      'read, wait under the shimmer only after a moment', (tester) async {
    final gate = Completer<void>();
    final repo = MemoryBookmarksRepository()
      ..items = [
        Bookmark(ref: const AyahRef(1, 1), createdAt: DateTime.utc(2026, 1)),
      ]
      ..hold = gate.future;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookmarksRepositoryProvider.overrideWithValue(repo),
          quranMetadataSourceProvider.overrideWithValue(
            FakeQuranMetadataSource(),
          ),
          quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: BookmarksList(onOpen: (_) {})),
        ),
      ),
    );
    await tester.pump();
    // A quick read shows no loader at all.
    expect(find.byType(AppShimmer), findsNothing);
    await tester.pump(AppTokens.loaderDelay);
    expect(find.byType(AppShimmer), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(AppShimmer), findsNothing);
    expect(find.textContaining('الفاتحة'), findsWidgets);
  });

  testWidgets('copy puts the ayah and its reference on the clipboard', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final container = _container(MemoryBookmarksRepository());
    final text = await container.read(quranTextProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showAyahActions(
                  context,
                  HafsAyahTexts(text, fontFamily: 'KfgqpcHafs'),
                  const AyahRef(2, 255),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('البقرة · آية ٢٥٥'), findsOneWidget);
    await tester.tap(find.text('نسخ الآية'));
    await tester.pumpAndSettle();
    // The ayah with tashkeel and its number, then where it is: surah, ayah
    // and page.
    expect(
      copied,
      startsWith('\u200F﴿${text.uthmani(const AyahRef(2, 255))} (٢٥٥)﴾'),
    );
    expect(copied, endsWith('\n\u200F[البقرة: ٢٥٥ · صفحة ٤٢]'));
    expect(find.text('تم نسخ الآية'), findsOneWidget);
  });

  testWidgets('bookmarking from the sheet shows it in the index\'s bookmarks', (
    tester,
  ) async {
    final repo = MemoryBookmarksRepository();
    final container = _container(repo);
    final text = await container.read(quranTextProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => Column(
                children: [
                  TextButton(
                    onPressed: () => showAyahActions(
                      context,
                      HafsAyahTexts(text, fontFamily: 'KfgqpcHafs'),
                      const AyahRef(2, 255),
                    ),
                    child: const Text('open'),
                  ),
                  Expanded(child: BookmarksList(onOpen: (_) {})),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('لا توجد علامات بعد'), findsOneWidget);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة علامة'));
    await tester.pumpAndSettle();
    expect(repo.items.single.ref, const AyahRef(2, 255));
    expect(find.text('البقرة · آية ٢٥٥'), findsOneWidget);
    expect(find.text('لا توجد علامات بعد'), findsNothing);

    // The sheet is gone by now; Undo must still work without its `ref`.
    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(repo.items, isEmpty);
    expect(find.text('لا توجد علامات بعد'), findsOneWidget);
  });
}
