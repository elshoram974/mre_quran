import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/maps/google_storage.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/maps/map_services.dart';
import 'package:mre_quran/core/maps/place_search.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/app_pin_map.dart';
import 'package:mre_quran/core/widgets/pinch_zoom.dart';
import 'package:mre_quran/core/widgets/place_name_credit.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer/presentation/location_problem_notice.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_location_picker_page.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../helpers/adhan_fixtures.dart';
import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/fake_maps.dart';
import '../../helpers/memory_settings_repository.dart';

import 'package:mre_quran/core/maps/place_name_provider.dart';
import 'package:mre_quran/core/maps/place_name.dart';

class _Names implements PlaceNameSource {
  @override
  Future<PlaceName?> nameOf(
    MapPoint place,
    Locale locale, {
    Future<void>? cancel,
  }) async => PlaceName(
    place.latitude > 40 ? 'Istanbul, Türkiye' : 'القاهرة، مصر',
    PlaceSource.openStreetMap,
  );
}

class _Search implements PlaceSuggestionSource {
  _Search(this.found);

  final List<PrayerPlace> found;

  /// The point the last search preferred places near.
  MapPoint? near;

  @override
  Future<List<PlaceSuggestion>> suggest(
    String query, {
    required Locale locale,
    MapPoint? near,
    Completer<void>? cancel,
  }) async {
    this.near = near;
    return [
      for (final place in found)
        PlaceSuggestion((latitude: place.latitude, longitude: place.longitude)),
    ];
  }

  @override
  Future<PlaceSuggestion> pick(
    PlaceSuggestion suggestion, {
    required Locale locale,
    MapPoint? near,
  }) async => suggestion;
}

/// Google's way: names with no point, which the pick brings.
class _GoogleSearch implements PlaceSuggestionSource {
  @override
  Future<List<PlaceSuggestion>> suggest(
    String query, {
    required Locale locale,
    MapPoint? near,
    Completer<void>? cancel,
  }) async => const [
    PlaceSuggestion(
      null,
      name: 'حديقة الأزهر',
      detail: 'القاهرة، مصر',
      label: 'حديقة الأزهر، القاهرة، مصر',
      source: PlaceSource.google,
      placeId: 'ChIJ1',
    ),
  ];

  @override
  Future<PlaceSuggestion> pick(
    PlaceSuggestion suggestion, {
    required Locale locale,
    MapPoint? near,
  }) async => suggestion.at((latitude: 30.04, longitude: 31.24));
}

final _cairo = PrayerPlace(30.04, 31.24);
final _istanbul = PrayerPlace(41.01, 28.97);

void main() {
  late FakeMaps maps;
  late MemoryPrayerRepository repository;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    maps = FakeMaps();
    GoogleMapsFlutterPlatform.instance = maps;
    repository = MemoryPrayerRepository();
  });

  Future<void> open(
    WidgetTester tester, {
    String locale = 'ar',
    Size size = const Size(390, 844),
    double textScale = 1,
    ThemeData? theme,
    List<PrayerPlace> found = const [],
    PlaceSuggestionSource? search,
    FakeLocationSource? location,
    PlaceNameSource? names,
    PrayerLocationPickerPage page = const PrayerLocationPickerPage(),
    ValueChanged<PrayerPlace?>? popped,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () async {
                final chosen = await context.push<PrayerPlace>('/map');
                popped?.call(chosen);
              },
              child: const Text('open'),
            ),
          ),
        ),
        GoRoute(path: '/map', builder: (_, _) => page),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          googleMapsAvailableProvider.overrideWith((ref) => true),
          reminderSchedulerProvider.overrideWithValue(FakeReminderScheduler()),
          prayerRepositoryProvider.overrideWithValue(repository),
          adhanPlatformProvider.overrideWithValue(FakeAdhanPlatform()),
          locationSourceProvider.overrideWithValue(
            location ?? FakeLocationSource(),
          ),
          clockProvider.overrideWithValue(() => DateTime(2026, 10, 8, 9)),
          placeNameSourceProvider.overrideWithValue(names ?? _Names()),
          placeSuggestionSourceProvider.overrideWithValue(
            search ?? _Search(found),
          ),
          settingsRepositoryProvider.overrideWithValue(
            MemorySettingsRepository(),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: Locale(locale),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: theme ?? AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  FilledButton saveButton(WidgetTester tester) => tester.widget<FilledButton>(
    find.widgetWithText(FilledButton, 'استخدم هذا الموقع'),
  );

  testWidgets('says what to do, that no place is chosen, and how to use the '
      'phone\'s own', (tester) async {
    await open(tester);
    expect(
      find.text('حرّك الخريطة حتى يشير رأس العلامة إلى مكانك'),
      findsOneWidget,
    );
    expect(find.text('لم تختر مكانًا بعد'), findsOneWidget);
    expect(find.text('الخريطة والبحث يحتاجان إلى الإنترنت.'), findsOneWidget);
    // The map has its own zoom: no text-size pinch is laid over it.
    expect(find.byType(PinchZoom), findsNothing);
    // The way to the phone's own location is on the map, with a name.
    expect(
      find.descendant(
        of: find.byType(AppPinMap),
        matching: find.byTooltip('استخدم موقعي الحالي'),
      ),
      findsOneWidget,
    );
    expect(saveButton(tester).onPressed, isNull);
  });

  testWidgets('the button on the map goes to where the person is, and saves '
      'it as their own location', (tester) async {
    await open(tester, location: FakeLocationSource(requestResult: _cairo));
    await tester.tap(find.byTooltip('استخدم موقعي الحالي'));
    await tester.pump();
    await tester.pump();
    expect(maps.camera, isNotEmpty);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('القاهرة'), findsOneWidget);
    // The map coming to rest there keeps the fix as it was read.
    maps.pan(const LatLng(30.04, 31.24));
    await tester.pump();
    expect(find.text('القاهرة'), findsOneWidget);
    await tester.tap(find.text('استخدم هذا الموقع'));
    await tester.pumpAndSettle();
    expect(repository.place?.latitude, 30.04);
    expect(repository.settings.automaticLocation, isTrue);
  });

  testWidgets('a location that cannot be read says why under the map', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byTooltip('استخدم موقعي الحالي'));
    await tester.pumpAndSettle();
    expect(find.byType(LocationProblemNotice), findsOneWidget);
    expect(saveButton(tester).onPressed, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the pin is red and its tip is marked', (tester) async {
    await open(tester);
    final pin = tester.widget<Icon>(find.byIcon(Icons.location_pin));
    expect(pin.color, AppTheme.light.colorScheme.error);
  });

  testWidgets('moving the map chooses the place, names it, and saves it', (
    tester,
  ) async {
    await open(tester);
    maps.pan(const LatLng(30.04, 31.24));
    await tester.pump();
    await tester.pump();
    expect(find.text('جارٍ معرفة اسم المكان…'), findsOneWidget);
    expect(find.textContaining('الإحداثيات'), findsOneWidget);
    expect(saveButton(tester).onPressed, isNotNull);
    // A moment after the map stops, the place has a name.
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('القاهرة'), findsOneWidget);
    expect(find.text('مصر'), findsOneWidget);
    await tester.tap(find.text('استخدم هذا الموقع'));
    await tester.pumpAndSettle();
    expect(repository.place?.latitude, 30.04);
    expect(repository.place?.name, 'القاهرة، مصر');
    // Back where it came from.
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('a point no one can name shows its numbers and says so', (
    tester,
  ) async {
    await open(tester, names: FakePlaceNameSource());
    maps.pan(const LatLng(30.04, 31.24));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.text('جارٍ معرفة اسم المكان…'), findsNothing);
    expect(find.textContaining('الإحداثيات'), findsOneWidget);
    expect(
      find.text('تعذّرت معرفة اسم المكان، ويمكنك استخدام هذه النقطة.'),
      findsOneWidget,
    );
    expect(saveButton(tester).onPressed, isNotNull);
  });

  testWidgets('a saved name OpenStreetMap gave is credited in the card', (
    tester,
  ) async {
    repository.place = _cairo.withName(
      'القاهرة، مصر',
      language: 'ar',
      source: PlaceSource.openStreetMap,
    );
    await open(tester);
    expect(find.byType(PlaceNameCredit), findsOneWidget);
  });

  testWidgets('a search that finds several places lists them by name', (
    tester,
  ) async {
    await open(tester, found: [_cairo, _istanbul]);
    await tester.enterText(find.byType(EditableText), 'x');
    await tester.tap(find.byTooltip('ابحث عن المكان'));
    await tester.pumpAndSettle();
    expect(find.text('القاهرة، مصر'), findsOneWidget);
    expect(find.text('Istanbul, Türkiye'), findsOneWidget);
    // The numbers stay under each name.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('place-suggestions')),
        matching: find.textContaining('الإحداثيات'),
      ),
      findsNWidgets(2),
    );
    await tester.tap(find.text('Istanbul, Türkiye'));
    await tester.pumpAndSettle();
    expect(saveButton(tester).onPressed, isNotNull);
    expect(find.text('Istanbul, Türkiye'), findsNothing);
  });

  testWidgets('a Google suggestion is picked for its point, its text heads '
      'the card but is never saved', (tester) async {
    await open(tester, search: _GoogleSearch());
    await tester.enterText(find.byType(EditableText), 'x');
    await tester.tap(find.byTooltip('ابحث عن المكان'));
    await tester.pumpAndSettle();
    expect(find.text('حديقة الأزهر'), findsOneWidget);
    expect(find.text('Google Maps'), findsOneWidget);
    await tester.tap(find.text('حديقة الأزهر'));
    await tester.pump();
    await tester.pump();
    // Shown at once, in Google's words, while the point is named.
    expect(find.text('حديقة الأزهر'), findsOneWidget);
    expect(find.text('القاهرة، مصر'), findsOneWidget);
    expect(saveButton(tester).onPressed, isNotNull);
    await tester.pump(const Duration(milliseconds: 600));
    // What was picked stays; under it, what will be saved.
    expect(find.text('حديقة الأزهر'), findsOneWidget);
    expect(find.text('القاهرة، مصر'), findsOneWidget);
    await tester.tap(find.text('استخدم هذا الموقع'));
    await tester.pumpAndSettle();
    expect(repository.place?.latitude, 30.04);
    expect(repository.place?.name, 'القاهرة، مصر');
    expect(repository.place?.nameLanguage, 'ar');
    expect(repository.place?.nameSource, PlaceSource.openStreetMap);
  });

  testWidgets('saved before the point is named, a Google suggestion\'s text '
      'is not what is kept', (tester) async {
    await open(tester, search: _GoogleSearch());
    await tester.enterText(find.byType(EditableText), 'x');
    await tester.tap(find.byTooltip('ابحث عن المكان'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حديقة الأزهر'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('استخدم هذا الموقع'));
    await tester.pumpAndSettle();
    expect(repository.place?.name, isNot(contains('حديقة الأزهر')));
  });

  testWidgets('a search prefers places near the choice, and none before one '
      'is made', (tester) async {
    final search = _Search([_cairo]);
    await open(tester, search: search);
    await tester.enterText(find.byType(EditableText), 'x');
    await tester.tap(find.byTooltip('ابحث عن المكان'));
    await tester.pumpAndSettle();
    expect(search.near, isNull);
    await tester.tap(find.text('القاهرة، مصر'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'y');
    await tester.tap(find.byTooltip('ابحث عن المكان'));
    await tester.pumpAndSettle();
    expect(search.near?.latitude, 30.04);
  });

  testWidgets('a picker for the mosques opens where asked, and gives the '
      'choice back without saving it', (tester) async {
    PrayerPlace? chosen;
    repository.place = _cairo;
    await open(
      tester,
      page: PrayerLocationPickerPage.searchAround(from: _istanbul),
      popped: (place) => chosen = place,
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(
      find.text('للبحث عن المساجد فقط، ومكان مواقيت الأذان يبقى كما هو.'),
      findsOneWidget,
    );
    expect(find.text('استخدم هذا الموقع'), findsNothing);
    await tester.tap(find.text('ابحث عن المساجد هنا'));
    await tester.pumpAndSettle();
    expect(chosen, _istanbul);
    expect(chosen?.name, isNotNull);
    expect(repository.place, _cairo);
  });

  testWidgets('a picker for the mosques with no place shows the world, not '
      'the saved place', (tester) async {
    repository.place = _cairo;
    await open(tester, page: const PrayerLocationPickerPage.searchAround());
    expect(find.text('لم تختر مكانًا بعد'), findsOneWidget);
  });

  testWidgets('a search that finds nothing says so in red', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(EditableText), 'x');
    await tester.tap(find.byTooltip('ابحث عن المكان'));
    await tester.pumpAndSettle();
    expect(find.text('لم نجد مكانًا بهذا الاسم.'), findsOneWidget);
  });

  for (final (name, locale, size, scale, theme) in [
    ('English, dark', 'en', const Size(390, 844), 1.0, AppTheme.dark),
    ('large text, compact', 'ar', const Size(320, 640), 2.0, AppTheme.light),
    ('a phone on its side', 'ar', const Size(844, 390), 1.0, AppTheme.light),
    ('expanded', 'en', const Size(1100, 800), 1.0, AppTheme.light),
  ]) {
    testWidgets('fits: $name', (tester) async {
      await open(
        tester,
        locale: locale,
        size: size,
        textScale: scale,
        theme: theme,
      );
      maps.pan(const LatLng(30.04, 31.24));
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.takeException(), isNull);
      // The map keeps its location button at every size.
      expect(
        find.byTooltip(
          locale == 'ar' ? 'استخدم موقعي الحالي' : 'Use my current location',
        ),
        findsOneWidget,
      );
      // The panel scrolls rather than push the map away: save is reachable.
      final save = find.byType(FilledButton).last;
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
