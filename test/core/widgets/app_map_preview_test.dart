import 'dart:convert';

import 'package:flutter_map/flutter_map.dart' as osm;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/maps/map_services.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_map_preview.dart';
import 'package:mre_quran/core/widgets/app_pin_map.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/fake_maps.dart';

void main() {
  setUp(() => GoogleMapsFlutterPlatform.instance = FakeMaps());

  for (final direction in TextDirection.values) {
    testWidgets('a tap anywhere opens the map, and the buttons leave its '
        'credit clear (${direction.name})', (tester) async {
      var opened = 0;
      var located = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [googleMapsAvailableProvider.overrideWith((ref) => true)],
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Directionality(
              textDirection: direction,
              child: Scaffold(
                body: AppMapPreview(
                  point: (latitude: 30, longitude: 31),
                  openTooltip: 'open',
                  onOpen: () => opened++,
                  actions: [
                    AppMapAction.myLocation(
                      tooltip: 'locate',
                      onPressed: () => located++,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final map = tester.getRect(find.byType(AppMapPreview));
      final locate = tester.getRect(find.byTooltip('locate'));
      final enlarge = tester.getRect(find.byTooltip('open'));

      await tester.tapAt(map.center);
      await tester.tap(find.byTooltip('open'));
      expect(opened, 2);
      await tester.tap(find.byTooltip('locate'));
      expect((opened, located), (2, 1));
      expect(map.bottom - locate.bottom, AppTokens.mapCreditClear);
      expect(locate.top, greaterThan(enlarge.bottom + AppTokens.spaceLarge));
    });
  }

  testWidgets('OpenStreetMap\'s credit is read without a press', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          googleMapsAvailableProvider.overrideWith((ref) => false),
          mapTileProviderProvider.overrideWithValue(_BlankTiles()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AppMapPreview(
              point: (latitude: 30, longitude: 31),
              openTooltip: 'open',
              onOpen: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('OpenStreetMap'), findsOneWidget);
    expect(find.byIcon(Icons.info_outline), findsNothing);
  });
}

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
