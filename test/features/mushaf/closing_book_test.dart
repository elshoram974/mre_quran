import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/mushaf/presentation/close_hint.dart';
import 'package:mre_quran/features/mushaf/presentation/closing_book.dart';
import 'package:mre_quran/features/mushaf/presentation/flip/book_flip.dart';
import 'package:mre_quran/features/mushaf/presentation/mushaf_cover.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

const _count = 6;

/// A book of six pages inside its covers.
class _Book extends StatefulWidget {
  const _Book({
    required this.page,
    this.spread = false,
    this.realistic = true,
    this.edition = MushafEditions.hafs,
    this.canClose = true,
  });

  final int page;
  final bool spread;
  final bool realistic;
  final MushafEdition edition;
  final bool canClose;

  @override
  State<_Book> createState() => _BookState();
}

class _BookState extends State<_Book> {
  late int page = widget.page;
  final List<BookEnd?> ends = [];

  void show(int number) => setState(() => page = number);

  @override
  Widget build(BuildContext context) => ClosingBook(
    edition: widget.edition,
    spread: widget.spread,
    page: page,
    pageCount: _count,
    canClose: () => widget.canClose,
    onClose: () {},
    onEnd: ends.add,
    facing: (_, number) => Center(child: Text('facing $number')),
    builder: (edges, keys) => BookFlip(
      controller: keys,
      pageCount: _count,
      spread: widget.spread,
      realistic: widget.realistic,
      page: page,
      edges: edges,
      pageBuilder: (_, number) => Center(child: Text('page $number')),
      onPageChanged: show,
    ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  _Book book, {
  String language = 'ar',
  bool still = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: still),
        child: child!,
      ),
      home: Scaffold(body: book),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _swipe(WidgetTester tester, double dx) async {
  await tester.fling(find.byType(ClosingBook), Offset(dx, 0), 1500);
  await tester.pumpAndSettle();
}

int _page(WidgetTester tester) =>
    tester.state<_BookState>(find.byType(_Book)).page;

MushafCover _cover(WidgetTester tester) =>
    tester.widget<MushafCover>(find.byType(MushafCover));

void main() {
  for (final spread in [false, true]) {
    for (final realistic in [false, true]) {
      for (final language in ['ar', 'en']) {
        final how =
            '${spread ? 'spread' : 'single'}, '
            '${realistic ? 'turning' : 'sliding'}, $language';

        testWidgets('a pull to the left closes the first page, a tap opens '
            'it ($how)', (tester) async {
          await _pump(
            tester,
            _Book(page: 1, spread: spread, realistic: realistic),
            language: language,
          );
          await _swipe(tester, -500);
          expect(_cover(tester).front, isTrue);
          expect(_cover(tester).spineOnRight, isTrue);
          await tester.tap(find.byType(MushafCover));
          await tester.pumpAndSettle();
          expect(find.byType(MushafCover), findsNothing);
          expect(_page(tester), 1);
          expect(tester.takeException(), isNull);
        });

        testWidgets('a pull to the right past the end closes, turns the book '
            'to its front, and opens where it was ($how)', (tester) async {
          final last = spread ? _count - 1 : _count;
          await _pump(
            tester,
            _Book(page: last, spread: spread, realistic: realistic),
            language: language,
          );
          await _swipe(tester, 500);
          expect(_cover(tester).front, isTrue);
          await _swipe(tester, -300);
          expect(find.byType(MushafCover), findsNothing);
          expect(_page(tester), last);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('the front cover follows the finger open', (tester) async {
    await _pump(tester, const _Book(page: 1));
    await _swipe(tester, -500);
    final closed = tester.getRect(find.byType(MushafCover));
    final hand = await tester.startGesture(closed.center);
    await hand.moveBy(const Offset(40, 0));
    await tester.pump();
    await hand.moveBy(const Offset(100, 0));
    await tester.pump();
    expect(tester.getRect(find.byType(MushafCover)), isNot(closed));
    await hand.moveBy(const Offset(300, 0));
    await hand.up();
    await tester.pumpAndSettle();
    expect(find.byType(MushafCover), findsNothing);
  });

  testWidgets('a second tap while the book turns back over changes nothing', (
    tester,
  ) async {
    await _pump(tester, const _Book(page: _count));
    await _swipe(tester, 500);
    final closed = tester.getSize(find.byType(MushafCover));
    await tester.tap(find.byType(ClosingBook));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byType(ClosingBook));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Still turning over at its closed size.
    expect(tester.getSize(find.byType(MushafCover)), closed);
    await tester.pumpAndSettle();
    expect(find.byType(MushafCover), findsNothing);
    expect(_page(tester), _count);
  });

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  for (final language in ['ar', 'en']) {
    testWidgets('the arrows turn as an Arabic book goes, and close and open it '
        'at the ends ($language)', (tester) async {
      const left = LogicalKeyboardKey.arrowLeft;
      const right = LogicalKeyboardKey.arrowRight;
      await _pump(tester, const _Book(page: 1), language: language);
      await press(tester, left);
      expect(_page(tester), 2);
      await press(tester, right);
      expect(_page(tester), 1);
      await press(tester, right);
      expect(find.byType(MushafCover), findsOneWidget);
      await press(tester, left);
      expect(find.byType(MushafCover), findsNothing);
      for (var page = 1; page < _count; page++) {
        await press(tester, left);
      }
      expect(_page(tester), _count);
      await press(tester, left);
      expect(find.byType(MushafCover), findsOneWidget);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(MushafCover), findsNothing);
    });
  }

  testWidgets('a held key stops at the first page instead of closing', (
    tester,
  ) async {
    await _pump(tester, const _Book(page: 2));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    expect(_page(tester), 1);
    expect(find.byType(MushafCover), findsNothing);
  });

  testWidgets('the open book says which end it stands at', (tester) async {
    await _pump(tester, const _Book(page: 3));
    final book = tester.state<_BookState>(find.byType(_Book));
    Future<void> arrive(int page) async {
      book.show(page);
      await tester.pumpAndSettle();
    }

    expect(book.ends, isEmpty);
    await arrive(1);
    await arrive(_count);
    await arrive(3);
    await arrive(1);
    // Closed, it stands at none; opened, at the same one again.
    await _swipe(tester, -500);
    await tester.tap(find.byType(MushafCover));
    await tester.pumpAndSettle();
    expect(book.ends, [
      BookEnd.front,
      BookEnd.back,
      null,
      BookEnd.front,
      null,
      BookEnd.front,
    ]);
  });

  testWidgets('a short slow pull springs back', (tester) async {
    await _pump(tester, const _Book(page: 1));
    await tester.timedDrag(
      find.byType(ClosingBook),
      const Offset(-120, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MushafCover), findsNothing);
  });

  testWidgets('a turn from inside the book never closes it', (tester) async {
    await _pump(tester, const _Book(page: 2));
    await _swipe(tester, -700);
    expect(find.byType(MushafCover), findsNothing);
    expect(_page(tester), 1);
  });

  testWidgets('a page asked for from elsewhere opens the book', (tester) async {
    await _pump(tester, const _Book(page: 1));
    await _swipe(tester, -500);
    tester.state<_BookState>(find.byType(_Book)).show(4);
    await tester.pumpAndSettle();
    expect(find.byType(MushafCover), findsNothing);
    expect(find.text('page 4'), findsOneWidget);
  });

  testWidgets('Back opens a closed book', (tester) async {
    await _pump(tester, const _Book(page: 1));
    await _swipe(tester, -500);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MushafCover), findsNothing);
  });

  testWidgets('with animations off it is closed and open at once', (
    tester,
  ) async {
    await _pump(tester, const _Book(page: _count), still: true);
    await tester.fling(find.byType(ClosingBook), const Offset(500, 0), 1500);
    await tester.pump();
    expect(_cover(tester).front, isTrue);
  });

  testWidgets('it stays open while it may not be closed', (tester) async {
    await _pump(tester, const _Book(page: 1, canClose: false));
    await _swipe(tester, -500);
    expect(find.byType(MushafCover), findsNothing);
  });

  testWidgets('each reading has its own cover, named on the front', (
    tester,
  ) async {
    final ornaments = <CoverOrnament>{};
    for (final edition in MushafEditions.all) {
      await tester.pumpWidget(const SizedBox());
      await _pump(tester, _Book(page: 1, edition: edition));
      await _swipe(tester, -500);
      expect(find.text('القرآن\nالكريم'), findsOneWidget);
      expect(find.text(edition.name('ar')), findsOneWidget);
      ornaments.add(coverOrnamentOf(edition));
    }
    expect(ornaments, hasLength(MushafEditions.all.length));
  });

  testWidgets('the hint stays to be read, goes, and plays again when its tab '
      'comes back', (tester) async {
    const words = 'اسحب من اليمين للشمال لتغلق المصحف وترى غلافه';
    Future<void> pump({required bool tab}) => tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: TickerMode(
          enabled: tab,
          child: const Scaffold(body: CloseHint(end: BookEnd.front)),
        ),
      ),
    );

    for (var visit = 0; visit < 2; visit++) {
      await pump(tab: true);
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      expect(find.text(words), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text(words), findsNothing);
      await pump(tab: false);
    }
  });

  testWidgets('a single page has the one facing it ready at either end', (
    tester,
  ) async {
    await _pump(tester, const _Book(page: 3));
    final book = tester.state<_BookState>(find.byType(_Book));
    Future<void> arrive(int page) async {
      book.show(page);
      await tester.pumpAndSettle();
    }

    expect(find.textContaining('facing'), findsNothing);
    await arrive(1);
    expect(find.text('facing 2'), findsOneWidget);
    await arrive(_count);
    expect(find.text('facing ${_count - 1}'), findsOneWidget);
    // Still there while the book is closing and closed.
    await _swipe(tester, 500);
    expect(find.byType(MushafCover), findsWidgets);
    expect(find.text('facing ${_count - 1}'), findsOneWidget);
  });

  testWidgets('two facing pages need no third', (tester) async {
    await _pump(tester, const _Book(page: 1, spread: true));
    expect(find.textContaining('facing'), findsNothing);
  });
}
