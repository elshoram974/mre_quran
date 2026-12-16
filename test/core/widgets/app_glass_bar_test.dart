import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/shell/glass_shell.dart';
import 'package:mre_quran/app/shell/shell_destination.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/layout/adaptive_layout.dart';
import 'package:mre_quran/core/theme/app_palette.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_glass_bar.dart';
import 'package:mre_quran/core/widgets/app_page_scaffold.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

/// The status bar of an iPhone 13 Pro.
const double _status = 47;

/// The foot of the floating bar.
const double _barFoot = _status + AppTokens.appBarHeight;

/// Nothing like any paper.
const Color _ink = Color(0xFFFF00FF);

const Key _screen = ValueKey('screen');

Future<void> _pump(
  WidgetTester tester, {
  required Widget home,
  String locale = 'ar',
  AppPaper paper = AppPaper.cream,
  TargetPlatform platform = TargetPlatform.iOS,
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: _status);
  tester.view.viewPadding = const FakeViewPadding(top: _status);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _screen,
      child: MaterialApp(
        locale: Locale(locale),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.of(paper, AppAccent.gold).copyWith(platform: platform),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The colours of the screen at [points], as it is painted.
Future<List<Color>> _colorsAt(WidgetTester tester, List<Offset> points) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_screen),
  );
  return (await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = (await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    ))!;
    final colors = [
      for (final point in points)
        () {
          final at = (point.dy.round() * image.width + point.dx.round()) * 4;
          return Color.fromARGB(
            bytes.getUint8(at + 3),
            bytes.getUint8(at),
            bytes.getUint8(at + 1),
            bytes.getUint8(at + 2),
          );
        }(),
    ];
    image.dispose();
    return colors;
  }))!;
}

/// The largest difference of a channel, of 255.
double _apart(Color a, Color b) =>
    [
      (a.r - b.r).abs(),
      (a.g - b.g).abs(),
      (a.b - b.b).abs(),
    ].reduce((x, y) => x > y ? x : y) *
    255;

/// A page whose one tall block of ink starts where `pagePadding` of the
/// page's own context says, above the scaffold, as many pages take it.
class _InkPage extends StatelessWidget {
  const _InkPage();

  @override
  Widget build(BuildContext context) => AppPageScaffold(
    title: 'Title',
    body: ListView(
      padding: pagePadding(context),
      children: const [
        ColoredBox(
          key: ValueKey('ink'),
          color: _ink,
          child: SizedBox(height: 2000),
        ),
      ],
    ),
  );
}

/// Points of the bar clear of its button and title, at both of its sides:
/// under the status bar, level with the title, and just above the bar's foot.
const List<Offset> _underBar = [
  Offset(100, 20),
  Offset(100, _status + 22),
  Offset(290, _status + 22),
  Offset(100, _barFoot - 2),
];

void main() {
  final ink = find.byKey(const ValueKey('ink'));

  for (final locale in ['ar', 'en']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('on iOS a page at rest starts below the bar, whichever '
          'context pads it ($locale, text $scale)', (tester) async {
        await _pump(
          tester,
          home: const _InkPage(),
          locale: locale,
          textScale: scale,
        );
        expect(tester.getRect(ink).top, _barFoot + AppTokens.pageEdge);

        await _pump(
          tester,
          home: AppPageScaffold(
            title: 'Title',
            body: Builder(
              builder: (context) => ListView(
                padding: pagePadding(context),
                children: const [Text('first line')],
              ),
            ),
          ),
          locale: locale,
          textScale: scale,
        );
        expect(
          tester.getRect(find.text('first line')).top,
          _barFoot + AppTokens.pageEdge,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final paper in [AppPaper.cream, AppPaper.navy, AppPaper.sepia]) {
    for (final locale in ['ar', 'en']) {
      testWidgets('nothing scrolled under the iOS bar shows through it '
          '(${paper.name}, $locale)', (tester) async {
        await _pump(
          tester,
          home: const _InkPage(),
          paper: paper,
          locale: locale,
        );
        await tester.drag(find.byType(ListView), const Offset(0, -400));
        await tester.pumpAndSettle();
        // The block now runs under the whole bar.
        expect(tester.getRect(ink).top, lessThan(0));

        final colors = await _colorsAt(tester, [
          ..._underBar,
          const Offset(100, 300),
        ]);
        final page = AppTheme.of(paper, AppAccent.gold).scaffoldBackgroundColor;
        for (final (i, color) in colors.take(_underBar.length).indexed) {
          expect(_apart(color, page), lessThan(2), reason: '${_underBar[i]}');
        }
        // Past the fade the page is untouched.
        expect(_apart(colors.last, _ink), lessThan(2));
      });
    }
  }

  for (final paper in [AppPaper.cream, AppPaper.navy]) {
    testWidgets('under the glass scaffold an icon with no colour of its own '
        'keeps the theme\'s, not system blue (${paper.name})', (tester) async {
      final wanted = AppTheme.of(paper, AppAccent.gold).iconTheme.color;
      final probe = Builder(
        builder: (context) {
          expect(IconTheme.of(context).color, wanted);
          return const Icon(Icons.chevron_right);
        },
      );

      await _pump(
        tester,
        paper: paper,
        home: AppPageScaffold(title: 'Title', body: probe),
      );
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);

      await _pump(
        tester,
        paper: paper,
        home: Builder(
          builder: (context) => GlassShell(
            bottomBar: true,
            destinations: ShellDestination.of(context),
            index: 1,
            onSelected: (_) {},
            child: probe,
          ),
        ),
      );
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    });
  }

  for (final inner in [true, false]) {
    testWidgets('on Android a page rests just below its bar, the status bar '
        'counted once (${inner ? 'its' : 'an outer'} context)', (tester) async {
      await _pump(
        tester,
        platform: TargetPlatform.android,
        home: Builder(
          builder: (outer) => AppPageScaffold(
            title: 'Title',
            body: Builder(
              builder: (context) => ListView(
                padding: pagePadding(inner ? context : outer),
                children: const [Text('first line')],
              ),
            ),
          ),
        ),
      );
      expect(
        tester.getRect(find.text('first line')).top,
        _status + kToolbarHeight + AppTokens.pageEdge,
      );
    });
  }

  testWidgets('Android keeps its Material bar', (tester) async {
    await _pump(
      tester,
      home: const _InkPage(),
      platform: TargetPlatform.android,
    );
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byType(AppGlassBar), findsNothing);
  });

  for (final showAppBar in [true, false]) {
    testWidgets('the glass shell draws the bar only when asked, so none lies '
        'over the Mushaf (showAppBar $showAppBar)', (tester) async {
      await _pump(
        tester,
        home: Builder(
          builder: (context) => GlassShell(
            bottomBar: true,
            destinations: ShellDestination.of(context),
            index: showAppBar ? 1 : 0,
            onSelected: (_) {},
            showAppBar: showAppBar,
            overContent: !showAppBar,
            child: const SizedBox.expand(),
          ),
        ),
      );
      expect(
        find.byType(AppGlassBar),
        showAppBar ? findsOneWidget : findsNothing,
      );
    });
  }
}
