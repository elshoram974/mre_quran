import 'dart:async';
import 'dart:convert';

import 'package:flutter_map/flutter_map.dart' as osm;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google;
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/maps/map_services.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_map_credit.dart';
import 'package:mre_quran/core/widgets/app_pin_map.dart';
import 'package:mre_quran/core/widgets/app_shimmer.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/fake_maps.dart';

/// Tiles that need no network: one clear pixel each.
class _BlankTiles extends osm.TileProvider {
  static final _pixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
  );

  @override
  ImageProvider getImage(
    osm.TileCoordinates coordinates,
    osm.TileLayer options,
  ) => MemoryImage(_pixel);
}

void main() {
  late FakeMaps maps;

  setUp(() {
    maps = FakeMaps();
    GoogleMapsFlutterPlatform.instance = maps;
  });

  const zoomIn = 'Zoom in';
  const zoomOut = 'Zoom out';
  const locate = 'My location';
  const expand = 'Full screen';

  final actions = [
    AppMapAction(icon: Icons.fullscreen, tooltip: expand, onPressed: () {}),
    AppMapAction.myLocation(tooltip: locate, onPressed: () {}),
  ];

  for (final usesGoogle in [true, false]) {
    testWidgets('a route and the mark under the pin are drawn on '
        '${usesGoogle ? 'Google' : 'OpenStreetMap'}\'s map, from the point '
        'under the pin as it moves', (tester) async {
      final controller = AppPinMapController();
      const mark = Key('mark');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            googleMapsAvailableProvider.overrideWith((ref) => usesGoogle),
            mapTileProviderProvider.overrideWithValue(_BlankTiles()),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.light,
            home: AppPinMap(
              initial: (latitude: 30, longitude: 31),
              zoom: 14,
              controller: controller,
              route: (from) => [
                [from, (latitude: 21, longitude: 39)],
              ],
              underPin: const SizedBox(key: mark),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      double start() => usesGoogle
          ? tester
                .widget<google.GoogleMap>(find.byType(google.GoogleMap))
                .polylines
                .single
                .points
                .first
                .latitude
          : (tester.widget(
              find.byType(osm.PolylineLayer),
            ) as osm.PolylineLayer).polylines.single.points.first.latitude;
      expect(start(), closeTo(30, 0.001));
      expect(find.byKey(mark), findsOneWidget);
      if (usesGoogle) {
        maps.pan(const google.LatLng(25, 31));
      } else {
        await controller.moveTo((latitude: 25, longitude: 31), 14);
      }
      await tester.pumpAndSettle();
      expect(start(), closeTo(25, 0.001));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a preview in a list makes Google\'s map once the list rests, '
      'and keeps it when it scrolls away and back', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [googleMapsAvailableProvider.overrideWith((ref) => true)],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light,
          home: ListView(
            controller: controller,
            children: const [
              SizedBox(height: 900),
              SizedBox(
                height: 200,
                child: AppPinMap.preview(
                  initial: (latitude: 30, longitude: 31),
                  zoom: 14,
                ),
              ),
              SizedBox(height: 3000),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final map = find.byType(google.GoogleMap, skipOffstage: false);
    // A finger still on the list, moving it: the map is not made yet.
    final drag = await tester.startGesture(
      tester.getCenter(find.byType(ListView)),
    );
    await drag.moveBy(const Offset(0, -30));
    await drag.moveBy(const Offset(0, -500));
    await tester.pump();
    expect(map, findsNothing);
    expect(find.byType(AppShimmer), findsOneWidget);
    await drag.up();
    await tester.pumpAndSettle();
    expect(map, findsOneWidget);
    expect(find.byType(AppShimmer), findsNothing);
    final made = tester.state(find.byType(AppPinMap, skipOffstage: false));
    controller.jumpTo(3000);
    await tester.pumpAndSettle();
    controller.jumpTo(500);
    await tester.pumpAndSettle();
    expect(tester.state(find.byType(AppPinMap, skipOffstage: false)), made);
  });

  Future<void> pumpMap(
    WidgetTester tester, {
    required Size size,
    String locale = 'en',
    bool google = true,
    double textScale = 1,
    String? hint,
    VoidCallback? onIdle,
  }) async {
    tester.view.physicalSize = const Size(1200, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          googleMapsAvailableProvider.overrideWith((ref) => google),
          mapTileProviderProvider.overrideWithValue(_BlankTiles()),
        ],
        child: MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Scaffold(
            body: Center(
              child: SizedBox.fromSize(
                size: size,
                child: AppPinMap(
                  initial: (latitude: 30.04, longitude: 31.24),
                  zoom: 16,
                  hint: hint,
                  onIdle: onIdle,
                  actions: actions,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Where each button that is shown stands.
  List<Rect> buttons(WidgetTester tester, List<String> tooltips) => [
    for (final tooltip in tooltips)
      if (find.byTooltip(tooltip).evaluate().isNotEmpty)
        tester.getRect(find.byTooltip(tooltip)),
  ];

  /// Whether no two of [rects] share a point.
  bool apart(List<Rect> rects) {
    for (var i = 0; i < rects.length; i++) {
      for (var j = i + 1; j < rects.length; j++) {
        if (rects[i].overlaps(rects[j])) return false;
      }
    }
    return true;
  }

  for (final (locale, google) in [
    ('en', true),
    ('ar', true),
    ('en', false),
    ('ar', false),
  ]) {
    final names = locale == 'en'
        ? [zoomIn, zoomOut, expand, locate]
        : ['تكبير الخريطة', 'تصغير الخريطة', expand, locate];
    final maker = google ? 'Google' : 'OpenStreetMap';

    testWidgets('$maker, $locale: the buttons stand apart at the bottom end, '
        'clear of the logo', (tester) async {
      await pumpMap(
        tester,
        size: const Size(390, 420),
        locale: locale,
        google: google,
        hint: 'Move the map',
      );
      final map = tester.getRect(find.byType(AppPinMap));
      final shown = buttons(tester, names);
      expect(shown, hasLength(4));
      expect(apart(shown), isTrue);
      for (final button in shown) {
        expect(button.width, greaterThanOrEqualTo(AppTokens.minTarget));
        expect(button.height, greaterThanOrEqualTo(AppTokens.minTarget));
        expect(map.contains(button.topLeft), isTrue);
        expect(
          button.bottom,
          lessThanOrEqualTo(
            map.bottom - AppTokens.spaceSmall - AppTokens.mapLogoRoom,
          ),
        );
      }
      // One column at the end side, the right in English and the left in
      // Arabic, centred on the location button: the largest, at the edge.
      final location = shown.last;
      expect(location.width, AppTokens.mapMainTarget);
      for (final button in shown) {
        expect(button.center.dx, location.center.dx);
      }
      if (locale == 'en') {
        expect(location.right, map.right - AppTokens.spaceSmall);
      } else {
        expect(location.left, map.left + AppTokens.spaceSmall);
      }
      // The zoom buttons come first, the page's own last, nearest the
      // bottom.
      expect(shown.first.top, lessThan(shown.last.top));
      final hintAt = tester.getRect(find.text('Move the map'));
      expect(shown.any(hintAt.overlaps), isFalse);
      if (!google) {
        final credit = tester.getRect(find.byType(AppMapCredit));
        expect(shown.any(credit.overlaps), isFalse);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a short, wide map puts the zoom buttons in a second column', (
    tester,
  ) async {
    await pumpMap(tester, size: const Size(390, 200), hint: 'Move the map');
    final shown = buttons(tester, [zoomIn, zoomOut, expand, locate]);
    expect(shown, hasLength(4));
    expect(apart(shown), isTrue);
    // No room for the hint as well.
    expect(find.text('Move the map'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a short, narrow map keeps the page buttons and drops zoom', (
    tester,
  ) async {
    await pumpMap(tester, size: const Size(240, 200));
    expect(find.byTooltip(zoomIn), findsNothing);
    expect(find.byTooltip(zoomOut), findsNothing);
    expect(apart(buttons(tester, [expand, locate])), isTrue);
    expect(find.byTooltip(locate), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a strip of a map keeps the first page button it has room for', (
    tester,
  ) async {
    await pumpMap(tester, size: const Size(390, 140));
    expect(find.byTooltip(expand), findsOneWidget);
    expect(find.byTooltip(locate), findsNothing);
    expect(find.byTooltip(zoomIn), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the location button spins and takes no tap while at work', (
    tester,
  ) async {
    var taps = 0;
    Future<void> pumpButton({required bool busy}) => tester.pumpWidget(
      ProviderScope(
        overrides: [
          googleMapsAvailableProvider.overrideWith((ref) => false),
          mapTileProviderProvider.overrideWithValue(_BlankTiles()),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light,
          home: Scaffold(
            body: AppPinMap(
              initial: (latitude: 30.04, longitude: 31.24),
              zoom: 16,
              actions: [
                AppMapAction.myLocation(
                  tooltip: locate,
                  busy: busy,
                  onPressed: () => taps++,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await pumpButton(busy: true);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byTooltip(locate));
    expect(taps, 0);
    await pumpButton(busy: false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.byTooltip(locate));
    expect(taps, 1);
  });

  testWidgets('a map too short for the logo shows no button', (tester) async {
    await pumpMap(tester, size: const Size(390, 50));
    expect(buttons(tester, [zoomIn, zoomOut, expand, locate]), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the largest text cuts the hint short, never the buttons', (
    tester,
  ) async {
    await pumpMap(
      tester,
      size: const Size(240, 260),
      textScale: 3,
      hint: 'Move the map until the pin is on the mosque, then press send',
    );
    expect(find.byTooltip(expand), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the hint never lies over the pin', (tester) async {
    await pumpMap(
      tester,
      size: const Size(320, 280),
      textScale: 2,
      hint: 'Move the map until the pin is on the mosque, then press send',
    );
    final hint = tester.getRect(find.textContaining('Move the map until'));
    final pin = tester.getRect(find.byIcon(Icons.location_pin));
    expect(hint.bottom, lessThanOrEqualTo(pin.top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Google\'s map is made once its page has come in', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [googleMapsAvailableProvider.overrideWith((ref) => true)],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light,
          home: const Scaffold(),
        ),
      ),
    );
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(
            MaterialPageRoute<void>(
              builder: (context) => const Scaffold(
                body: AppPinMap(
                  initial: (latitude: 30.04, longitude: 31.24),
                  zoom: 16,
                ),
              ),
            ),
          ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(AppPinMap), findsOneWidget);
    expect(find.byType(google.GoogleMap), findsNothing);
    await tester.pumpAndSettle();
    expect(find.byType(google.GoogleMap), findsOneWidget);
  });

  testWidgets('on Google the zoom buttons zoom one step', (tester) async {
    await pumpMap(tester, size: const Size(390, 420));
    await tester.tap(find.byTooltip(zoomIn));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(zoomOut));
    await tester.pumpAndSettle();
    expect(
      [for (final update in maps.camera) update.toJson()],
      [
        ['zoomIn'],
        ['zoomOut'],
      ],
    );
  });

  testWidgets('on OpenStreetMap the zoom buttons zoom one step, and say the '
      'map is at rest', (tester) async {
    var idle = 0;
    await pumpMap(
      tester,
      size: const Size(390, 420),
      google: false,
      onIdle: () => idle++,
    );
    double zoom() =>
        osm.MapCamera.of(tester.element(find.byType(AppMapCredit))).zoom;
    expect(zoom(), 16);
    await tester.tap(find.byTooltip(zoomIn));
    await tester.pumpAndSettle();
    expect(zoom(), 17);
    await tester.tap(find.byTooltip(zoomOut));
    await tester.tap(find.byTooltip(zoomOut));
    await tester.pumpAndSettle();
    expect(zoom(), 15);
    expect(idle, 3);
  });
}
