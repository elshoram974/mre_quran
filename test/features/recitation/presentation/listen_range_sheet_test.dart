import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/domain/playlist.dart';
import 'package:mre_quran/features/recitation/presentation/listen_range_sheet.dart';

import '../../../helpers/listen_page_app.dart';
import '../../../helpers/playlists_app.dart' show testPlaylist;

Finder _text(String text) => find.textContaining(text);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settle(tester);
}

Finder _in(String key, Finder matching) =>
    find.descendant(of: find.byKey(ValueKey(key)), matching: matching);

Future<ListenPageHarness> _pumpSheet(
  WidgetTester tester, {
  int surah = 67,
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  Size size = const Size(390, 1800),
  double textScale = 1,
  MushafEdition edition = MushafEditions.hafs,
  ListenRangeMode mode = ListenRangeMode.play,
  String? playlistId,
  List<Playlist> playlists = const [],
}) async {
  // The metadata is read by the page's providers: wrap the sheet in a
  // builder that finds the surah after it loaded.
  return pumpListenPage(
    tester,
    locale: locale,
    theme: theme,
    size: size,
    textScale: textScale,
    edition: edition,
    playlists: playlists,
    home: Scaffold(
      body: Consumer(
        builder: (context, ref, _) {
          final metadata = ref.watch(quranMetadataProvider).value;
          if (metadata == null) return const SizedBox.shrink();
          return SingleChildScrollView(
            child: ListenRangeSheet(
              surah: metadata.surahs[surah - 1],
              mode: mode,
              playlistId: playlistId,
            ),
          );
        },
      ),
    ),
  );
}

/// Chooses [name] in the surah list opened from the picker of [which].
Future<void> _pickSurah(WidgetTester tester, String which, String name) async {
  await _tap(tester, _in(which, find.byType(OutlinedButton)));
  await tester.enterText(find.byType(TextField), name);
  await settle(tester);
  await tester.tap(find.widgetWithText(ListTile, name).first);
  await settle(tester);
}

void main() {
  testWidgets('starts as the whole tapped surah, in a live summary line', (
    tester,
  ) async {
    await _pumpSheet(tester);
    expect(_text('تشغيل مقطع'), findsOneWidget);
    expect(_text('الآيات ١–٣٠'), findsOneWidget);
    expect(_text('٣٠ آية'), findsOneWidget);
  });

  testWidgets('steps inside the surah, and plays the passage', (tester) async {
    final h = await _pumpSheet(tester);
    await _tap(tester, _in('spanFrom', find.byTooltip('رقم الآية التالية')));
    await _tap(tester, _in('spanFrom', find.byTooltip('رقم الآية التالية')));
    await _tap(tester, _in('spanTo', find.byTooltip('رقم الآية السابقة')));
    expect(_text('الآيات ٣–٢٩'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('span-play')));
    expect(h.state.item!.surah, 67);
    expect(h.state.item!.ayah, 3);
    expect(h.state.queue.items.last.ayah, 29);
  });

  testWidgets('a passage across surahs: summary, count and the queue', (
    tester,
  ) async {
    final h = await _pumpSheet(tester);
    await _pickSurah(tester, 'spanTo', 'القلم');
    // Al-Mulk 30 ayahs, then Al-Qalam 52.
    expect(_text('من الملك ١ إلى القلم ٥٢'), findsOneWidget);
    expect(_text('٨٢ آية'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('span-play')));
    expect(h.state.queue.items.first.surah, 67);
    expect(h.state.queue.items.last.surah, 68);
    expect(h.state.queue.items.last.ayah, 52);
  });

  testWidgets('moving the start past the end pushes the end', (tester) async {
    await _pumpSheet(tester);
    await _pickSurah(tester, 'spanFrom', 'القلم');
    // The start is now 68:1, after the end 67:30: the end follows it.
    expect(_text('الآية ١'), findsWidgets);
    expect(_text('آية واحدة'), findsOneWidget);
  });

  testWidgets('moving the end before the start pulls the start back', (
    tester,
  ) async {
    await _pumpSheet(tester);
    await _pickSurah(tester, 'spanTo', 'الفاتحة');
    // The end is 1:7, before the start 67:1: the start comes back to it.
    expect(_text('آية واحدة'), findsOneWidget);
    expect(_text('الآية ٧'), findsWidgets);
  });

  testWidgets('the ayah of an end stays inside its surah', (tester) async {
    await _pumpSheet(tester, surah: 1);
    for (var i = 0; i < 10; i++) {
      await _tap(tester, _in('spanFrom', find.byTooltip('رقم الآية التالية')));
    }
    expect(_text('آية واحدة'), findsOneWidget);
    expect(_text('الآية ٧'), findsWidgets);
  });

  testWidgets('the surah picker searches by name', (tester) async {
    await _pumpSheet(tester);
    await _tap(tester, _in('spanTo', find.byType(OutlinedButton)));
    expect(find.byType(ListTile), findsWidgets);
    await tester.enterText(find.byType(TextField), 'الكهف');
    await settle(tester);
    expect(find.widgetWithText(ListTile, 'الكهف'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'البقرة'), findsNothing);
    await tester.enterText(find.byType(TextField), 'ؤؤؤؤ');
    await settle(tester);
    expect(_text('لا توجد سورة بهذا الاسم'), findsOneWidget);
  });

  testWidgets('the repeat choice goes to the queue', (tester) async {
    final h = await _pumpSheet(tester);
    await _tap(tester, find.text('×٣'));
    await _tap(tester, find.byKey(const ValueKey('span-play')));
    expect(h.state.repeatQueue, 3);
  });

  testWidgets('play mode: «تشغيل» and «أضف إلى قائمة» are equal buttons', (
    tester,
  ) async {
    await _pumpSheet(tester);
    final play = tester.getSize(find.byKey(const ValueKey('span-play')));
    final add = tester.getSize(find.byKey(const ValueKey('span-add')));
    expect(play, add);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('span-play')),
        matching: find.text('تشغيل'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('span-add')), findsOneWidget);
  });

  testWidgets('add mode: no play button, stays open, counts what it added', (
    tester,
  ) async {
    final h = await _pumpSheet(
      tester,
      mode: ListenRangeMode.add,
      playlistId: 'p',
      playlists: [testPlaylist('p', 'قائمة', const [])],
    );
    expect(find.byKey(const ValueKey('span-play')), findsNothing);
    expect(_text('تكرار المقطع'), findsNothing);
    await _pickSurah(tester, 'spanTo', 'القلم');
    await _tap(tester, find.byKey(const ValueKey('span-add')));
    expect(_text('أُضيف ✓ (١)'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('span-add')));
    expect(_text('أُضيف ✓ (٢)'), findsOneWidget);
    final entries = h.playlists.value.single.entries;
    expect(entries, hasLength(2));
    expect(entries.first.from, const AyahRef(67, 1));
    expect(entries.first.to, const AyahRef(68, 52));
    // The reciter is stored: the current one by default.
    expect(entries.first.reciterId, isNotNull);
    expect(h.state.status.name, 'idle');
    expect(find.byKey(const ValueKey('span-done')), findsOneWidget);
  });

  testWidgets('the Hafs note shows only under another edition', (tester) async {
    await _pumpSheet(tester);
    expect(_text('الترقيم هنا'), findsNothing);
    await _pumpSheet(tester, edition: MushafEditions.warsh);
    expect(_text('الترقيم هنا بترقيم حفص'), findsOneWidget);
  });

  testWidgets('English and dark', (tester) async {
    await _pumpSheet(tester, locale: const Locale('en'), theme: AppTheme.dark);
    expect(_text('Play a passage'), findsOneWidget);
    expect(_text('Ayahs 1–30'), findsOneWidget);
    await _pickSurah(tester, 'spanTo', 'Al-Qalam');
    expect(tester.takeException(), isNull);
  });

  group('layouts', () {
    for (final (name, size, scale) in <(String, Size, double)>[
      ('compact', const Size(360, 1800), 1.0),
      ('medium', const Size(700, 1400), 1.0),
      ('expanded', const Size(1100, 1000), 1.0),
      ('2.0 text', const Size(360, 3200), 2.0),
    ]) {
      testWidgets('$name fits and its targets are 48 dp', (tester) async {
        await _pumpSheet(tester, size: size, textScale: scale);
        expect(tester.takeException(), isNull);
        final buttons = find.byWidgetPredicate(
          (w) => w is IconButton || w is ButtonStyleButton,
        );
        expect(buttons, findsWidgets);
        for (final element in buttons.evaluate()) {
          final box = element.renderObject! as RenderBox;
          expect(box.size.height, greaterThanOrEqualTo(AppTokens.minTarget));
          expect(box.size.width, greaterThanOrEqualTo(AppTokens.minTarget));
        }
      });
    }
  });
}
