import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/mosques/presentation/mosque_attribution.dart';
import 'package:mre_quran/features/mosques/presentation/mosque_sheet.dart';
import 'package:mre_quran/core/widgets/app_tile_card.dart';
import 'package:mre_quran/core/maps/google_maps_api.dart';
import 'package:mre_quran/core/widgets/app_prompt.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/config/app_config.dart';
import 'package:mre_quran/core/links/link_opener.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_shimmer.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/mosques/application/mosque_providers.dart';
import 'package:mre_quran/features/mosques/data/mosque_source.dart';
import 'package:mre_quran/features/mosques/domain/mosque.dart';
import 'package:mre_quran/core/widgets/app_pin_map.dart';
import 'package:mre_quran/features/mosques/presentation/mosque_add_page.dart';
import 'package:mre_quran/features/mosques/presentation/mosque_map_page.dart';
import 'package:mre_quran/features/prayer/data/location_source.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/mosques/presentation/mosques_page.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/fake_maps.dart';
import '../../helpers/mosque_fixtures.dart';
import '../../helpers/prayer_pages.dart';

/// A device that opens every link, and keeps them.
class _Links implements LinkOpener {
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return true;
  }
}

/// The sources the row of the mosque [name] is marked with: Google Maps,
/// OpenStreetMap.
(bool, bool) _sources(String name) {
  final row = find.ancestor(
    of: find.text(name),
    matching: find.byType(AppTileCard),
  );
  bool marks(IconData icon) => find
      .descendant(of: row, matching: find.byIcon(icon))
      .evaluate()
      .isNotEmpty;
  return (marks(googleMapsSourceIcon), marks(openStreetMapSourceIcon));
}

void main() {
  late FakeMosqueSource source;
  late FakeGoogleMosqueSource google;
  late _Links links;
  late FakeMaps maps;

  // The harness's place is 30.04, 31.24.
  final far = mosqueAt('way/2', 30.05, 31.24, name: 'جامع البعيد');
  final near = mosqueAt(
    'node/1',
    30.042,
    31.24,
    name: 'مسجد القريب',
    address: 'شارع النيل',
  );
  final unnamed = mosqueAt('node/3', 30.045, 31.24);

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    source = FakeMosqueSource()
      ..byRadius = {
        3000: [far, near, unnamed],
      };
    google = FakeGoogleMosqueSource();
    links = _Links();
    maps = FakeMaps();
    GoogleMapsFlutterPlatform.instance = maps;
  });

  /// Where the map was asked to open, and what it gives back.
  Object? openedAt;
  final picked = PrayerPlace(31.2, 29.9);

  Future<PrayerPageHarness> pump(
    WidgetTester tester, {
    String locale = 'ar',
    // Tall enough for the place card and three mosques under it.
    Size size = const Size(390, 1200),
    double textScale = 1,
    ThemeData? theme,
    FakeLocationSource? location,
    FakePlaceNameSource? names,
    Future<void>? hold,
    bool googleMaps = true,
  }) => pumpPrayerPage(
    tester,
    home: const MosquesPage(),
    locale: locale,
    size: size,
    textScale: textScale,
    theme: theme,
    hold: hold,
    location: location,
    names: names,
    googleMaps: googleMaps,
    overrides: [
      mosqueSourceProvider.overrideWithValue(source),
      googleMosqueSourceProvider.overrideWithValue(google),
      linkOpenerProvider.overrideWithValue(links),
    ],
    routes: [
      GoRoute(
        path: AppRoute.mosqueMap.path,
        builder: (_, state) => MosqueMapPage(initial: state.extra! as MapPoint),
      ),
      GoRoute(
        path: AppRoute.mosqueAdd.path,
        builder: (_, state) => MosqueAddPage(
          existing: state.extra is Mosque ? state.extra! as Mosque : null,
        ),
      ),
      GoRoute(
        path: AppRoute.mosquePlace.path,
        builder: (context, state) {
          openedAt = state.extra;
          return Scaffold(
            body: TextButton(
              onPressed: () => context.pop(picked),
              child: const Text('the place picker'),
            ),
          );
        },
      ),
    ],
  );

  testWidgets('reads the phone\'s place only on a labelled press', (
    tester,
  ) async {
    final location = FakeLocationSource(requestResult: PrayerPlace(30.1, 31.3));
    final harness = await pump(
      tester,
      location: location,
      names: FakePlaceNameSource('المعادي'),
    );
    // Opening the page searches around the saved place, and asks nothing.
    expect(location.requests, 0);
    expect(source.asked.first, (30.04, 31.24, 500));
    await tester.tap(find.text('استخدم موقعي الحالي'));
    await tester.pumpAndSettle();
    expect(location.requests, 1);
    expect(source.asked.last.$1, 30.1);
    // Where the person is now is named, and the prayer place stays.
    expect(find.textContaining('المعادي'), findsOneWidget);
    expect(harness.repository.place, PrayerPlace(30.04, 31.24));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a refused location is said, around the saved place still', (
    tester,
  ) async {
    final location = FakeLocationSource()..blocking = LocationProblem.denied;
    await pump(tester, location: location);
    final asked = source.asked.length;
    await tester.tap(find.text('استخدم موقعي الحالي'));
    await tester.pumpAndSettle();
    expect(location.requests, 1);
    expect(find.byType(Dialog), findsOneWidget);
    expect(source.asked.length, asked);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a place picked on the map is searched around and named, and '
      'the adhan\'s place stays', (tester) async {
    final location = FakeLocationSource();
    final harness = await pump(
      tester,
      location: location,
      names: FakePlaceNameSource('الإسكندرية'),
    );
    await tester.tap(find.text('اختر موقعًا من الخريطة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('the place picker'));
    await tester.pumpAndSettle();
    expect(source.asked.last.$1, 31.2);
    expect(find.textContaining('الإسكندرية'), findsOneWidget);
    expect(harness.repository.place, PrayerPlace(30.04, 31.24));
    expect(location.requests, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the map opens where the page is looking, not at the saved '
      'place', (tester) async {
    await pump(
      tester,
      location: FakeLocationSource(requestResult: PrayerPlace(30.1, 31.3)),
    );
    await tester.tap(find.text('استخدم موقعي الحالي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اختر موقعًا من الخريطة'));
    await tester.pumpAndSettle();
    expect(openedAt, PrayerPlace(30.1, 31.3));
  });

  testWidgets('searching elsewhere, says the adhan stayed, with the way to '
      'its place', (tester) async {
    await pump(
      tester,
      location: FakeLocationSource(requestResult: PrayerPlace(30.1, 31.3)),
    );
    const apart = 'هذا المكان للبحث عن المساجد فقط، ومواقيت الأذان لم تتغير.';
    const way = 'غيّر مكان الأذان من «مواقيت الصلاة»';
    // Around the saved place there is nothing to set apart.
    expect(find.text(apart), findsNothing);
    await tester.tap(find.text('استخدم موقعي الحالي'));
    await tester.pumpAndSettle();
    expect(find.text(apart), findsOneWidget);
    expect(find.text(way), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lists the mosques nearest first, around the prayer place', (
    tester,
  ) async {
    await pump(tester);
    expect(source.asked, [
      (30.04, 31.24, 500),
      (30.04, 31.24, 1000),
      (30.04, 31.24, 3000),
    ]);
    final nearAt = tester.getTopLeft(find.text('مسجد القريب')).dy;
    final unnamedAt = tester.getTopLeft(find.text('مسجد')).dy;
    final farAt = tester.getTopLeft(find.text('جامع البعيد')).dy;
    expect(nearAt, lessThan(unnamedAt));
    expect(unnamedAt, lessThan(farAt));
    // 222 m, rounded to ten, in the app's digits, as a tag; the address
    // stays under the name.
    expect(find.text('٢٢٠ م'), findsOneWidget);
    expect(find.text('شارع النيل'), findsOneWidget);
    // A kilometre and more is told in kilometres.
    expect(find.text('١.١ كم'), findsOneWidget);
    // Each row marked, and the source named once in words, after the list.
    expect(_sources('مسجد القريب'), (false, true));
    await revealOnPage(
      tester,
      find.text('بيانات الخريطة © المساهمون في OpenStreetMap'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a mosque opens the way to it on foot or by car', (tester) async {
    await pump(tester);
    await tester.tap(find.text('مسجد القريب'));
    await tester.pumpAndSettle();
    expect(find.text('على بُعد ٢٢٠ م'), findsOneWidget);
    await tester.tap(find.text('الطريق سيرًا على الأقدام'));
    await tester.pump();
    await tester.tap(find.text('الطريق بالسيارة'));
    await tester.pump();
    await tester.tap(find.text('افتحه في تطبيق الخرائط'));
    await tester.pump();
    expect(links.opened, [
      AppConfig.directions(30.042, 31.24, driving: false),
      AppConfig.directions(30.042, 31.24, driving: true),
      AppConfig.geo(30.042, 31.24, 'مسجد القريب'),
    ]);
    expect(
      links.opened.first.toString(),
      'https://www.google.com/maps/dir/?api=1&destination=30.042%2C31.24'
      '&travelmode=walking',
    );
  });

  testWidgets('widens the search when few are near', (tester) async {
    source.byRadius = {
      1000: [near],
      3000: [near, far, unnamed],
    };
    await pump(tester);
    expect(source.asked.map((asked) => asked.$3), [500, 1000, 3000]);
    expect(find.text('جامع البعيد'), findsOneWidget);
  });

  testWidgets('says when none is on the map, and offers to add one', (
    tester,
  ) async {
    source.byRadius = {};
    await pump(tester);
    expect(find.text('لا يوجد مسجد على الخريطة قربك'), findsOneWidget);
    expect(find.textContaining('١٠ كم'), findsOneWidget);
    expect(find.text('أضِف مسجدًا ناقصًا'), findsOneWidget);
  });

  testWidgets('says the phone is offline, and tries again', (tester) async {
    source.failure = const MosqueSourceException('down', offline: true);
    await pump(tester);
    expect(find.text('تعذّر جلب المساجد'), findsOneWidget);
    expect(
      find.text('تأكد من اتصالك بالإنترنت ثم حاول مرة أخرى.'),
      findsOneWidget,
    );
    source.failure = null;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('مسجد القريب'), findsOneWidget);
  });

  testWidgets('reports a missing mosque where the pin is', (tester) async {
    await pump(tester);
    await tester.tap(find.text('أضِف مسجدًا ناقصًا'));
    await tester.pumpAndSettle();
    final send = find.widgetWithText(FilledButton, 'أرسِل');
    // Nothing to send without a name.
    expect(tester.widget<FilledButton>(send).onPressed, isNull);
    maps.pan(const LatLng(30.0411, 31.2422));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'مسجد الرحمة');
    await tester.pump();
    await tester.ensureVisible(send);
    await tester.pumpAndSettle();
    await tester.tap(send);
    await tester.pumpAndSettle();
    final report = source.reported.single;
    expect((report.latitude, report.longitude), (30.0411, 31.2422));
    expect(report.name, 'مسجد الرحمة');
    expect(report.existing, isNull);
    expect(report.facilities, isEmpty);
    // Back on the list, with thanks.
    expect(find.byType(MosquesPage), findsOneWidget);
    expect(find.textContaining('شكرًا لك'), findsOneWidget);
  });

  testWidgets('offers OpenStreetMap itself when the report is not sent', (
    tester,
  ) async {
    source.reportFailure = const MosqueSourceException('HTTP 500');
    await pump(tester);
    await tester.tap(find.text('أضِف مسجدًا ناقصًا'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'مسجد');
    await tester.pump();
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'أرسِل'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'أرسِل'));
    await tester.pumpAndSettle();
    expect(source.reported, isEmpty);
    await tester.ensureVisible(find.text('افتح موقع الخريطة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('افتح موقع الخريطة'));
    await tester.pump();
    expect(links.opened.single, AppConfig.osmNewNote(30.04, 31.24));
  });

  testWidgets('the radius the person chooses is searched, and saved', (
    tester,
  ) async {
    source.byRadius = {
      3000: [near],
      10000: [near],
      5000: [near, far, unnamed],
    };
    final harness = await pump(tester);
    expect(find.text('جامع البعيد'), findsNothing);
    await revealOnPage(tester, find.text('تلقائي'));
    await tester.tap(find.text('تلقائي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('٥ كم').last);
    await tester.pumpAndSettle();
    expect(source.asked.last.$3, 5000);
    expect(find.text('جامع البعيد'), findsOneWidget);
    expect(harness.appSettings.settings.mosqueRadius, 5000);
  });

  testWidgets('lists the reports not yet on the map, each opening its note', (
    tester,
  ) async {
    source.openNotes = [
      MapNote(
        id: 77,
        latitude: 30.041,
        longitude: 31.24,
        text:
            'Missing mosque (amenity=place_of_worship, religion=muslim): '
            'مسجد الهدى',
        created: DateTime.utc(2026, 11, 20),
      ),
      MapNote(
        id: 78,
        latitude: 30.041,
        longitude: 31.24,
        text: 'A broken lamp',
        created: DateTime.utc(2026, 11, 20),
      ),
    ];
    await pump(tester);
    await revealOnPage(tester, find.text('بلاغات لم تُضَف بعد'));
    expect(find.text('مسجد الهدى'), findsOneWidget);
    expect(find.text('A broken lamp'), findsNothing);
    await tester.tap(find.text('مسجد الهدى'));
    await tester.pump();
    expect(
      links.opened.single.toString(),
      'https://www.openstreetmap.org/note/77',
    );
  });

  testWidgets('a mosque shows what the map says of it, or asks for it', (
    tester,
  ) async {
    source.byRadius = {
      1000: [
        near,
        far,
        const Mosque(
          id: 'node/5',
          latitude: 30.041,
          longitude: 31.24,
          names: {'': 'مسجد التقوى'},
          facilities: {
            MosqueFacility.wudu: true,
            MosqueFacility.toilets: false,
          },
          capacity: 300,
          phone: '0221234',
        ),
      ],
    };
    await pump(tester);
    await tester.tap(find.text('مسجد التقوى'));
    await tester.pumpAndSettle();
    expect(find.text('مكان للوضوء'), findsOneWidget);
    expect(find.text('دورات مياه: لا'), findsOneWidget);
    expect(find.text('يسع ٣٠٠ مصلٍّ'), findsOneWidget);
    await tester.tap(find.text('0221234'));
    await tester.pump();
    expect(links.opened.single, Uri(scheme: 'tel', path: '0221234'));
    Navigator.of(tester.element(find.text('مسجد التقوى').last)).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('مسجد القريب'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('لا تفاصيل عنه على الخريطة بعد'),
      findsOneWidget,
    );
  });

  testWidgets('a mosque with photos shows them, and a tap shows one whole', (
    tester,
  ) async {
    final photo = MosquePhoto.commons('Mosque.jpg')!;
    source.byRadius = {
      3000: [
        Mosque(
          id: 'node/9',
          latitude: 30.042,
          longitude: 31.24,
          names: const {'': 'مسجد الصور'},
          photos: [photo],
        ),
      ],
    };
    await pump(tester);
    await tester.tap(find.text('مسجد الصور'));
    await tester.pumpAndSettle();
    final strip = find.bySemanticsLabel(RegExp('مسجد الصور'));
    expect(find.byType(Image), findsOneWidget);
    expect(strip, findsWidgets);
    await tester.tap(find.byType(Image));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.byIcon(Icons.copyright_outlined));
    await tester.pumpAndSettle();
    expect(links.opened, contains(photo.page));
    expect(tester.takeException(), isNull);
  });

  testWidgets('details of a mosque are sent with what it has', (tester) async {
    await pump(tester);
    await tester.tap(find.text('مسجد القريب'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('أضِف تفاصيل عن المسجد'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      'مسجد القريب',
    );
    for (final facility in ['مكان للوضوء', 'مصلى للنساء']) {
      await tester.ensureVisible(find.text(facility));
      await tester.pumpAndSettle();
      await tester.tap(find.text(facility));
      await tester.pumpAndSettle();
    }
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, 'بجوار السوق');
    await tester.pump();
    final send = find.widgetWithText(FilledButton, 'أرسِل');
    await tester.ensureVisible(send);
    await tester.pumpAndSettle();
    await tester.tap(send);
    await tester.pumpAndSettle();
    final report = source.reported.single;
    expect(report.existing, near);
    expect((report.latitude, report.longitude), (30.042, 31.24));
    expect(report.facilities, {MosqueFacility.wudu, MosqueFacility.womenArea});
    expect(report.comment, 'بجوار السوق');
  });

  testWidgets('adding a missing mosque comes before the list', (tester) async {
    await pump(tester);
    final addAt = tester.getTopLeft(find.text('أضِف مسجدًا ناقصًا')).dy;
    expect(addAt, lessThan(tester.getTopLeft(find.text('مسجد القريب')).dy));
    // The count and the reach of the search are told as tags.
    expect(find.text('٣ مساجد'), findsOneWidget);
    expect(find.text('في حدود ٣ كم'), findsOneWidget);
  });

  testWidgets('shows rows in the shape of the tiles while it searches', (
    tester,
  ) async {
    final slow = Completer<void>();
    source = _SlowSource(slow.future)..byRadius = source.byRadius;
    // The page is pumped once, not settled: the shimmer never rests.
    final harness = await pump(tester, hold: Future.value());
    await tester.pump(AppTokens.loaderDelay + const Duration(milliseconds: 50));
    await tester.pump(AppTokens.loaderDelay + const Duration(milliseconds: 50));
    expect(find.byType(SkeletonBox), findsWidgets);
    expect(find.text('أضِف مسجدًا ناقصًا'), findsOneWidget);
    slow.complete();
    await tester.pumpAndSettle();
    expect(find.byType(SkeletonBox), findsNothing);
    expect(find.text('مسجد القريب'), findsOneWidget);
    expect(harness.appSettings.settings.mosqueRadius, 0);
  });

  testWidgets('a short radius can be chosen and is saved', (tester) async {
    source.byRadius = {
      300: [near],
    };
    final harness = await pump(tester);
    await revealOnPage(tester, find.text('تلقائي'));
    await tester.tap(find.text('تلقائي'));
    await tester.pumpAndSettle();
    expect(find.text('٣٠٠ م'), findsOneWidget);
    expect(find.text('٥٠٠ م'), findsOneWidget);
    expect(find.text('يبدأ بـ ٥٠٠ م ويتّسع حتى يجد ٣ مساجد'), findsOneWidget);
    await tester.tap(find.text('٣٠٠ م'));
    await tester.pumpAndSettle();
    expect(source.asked.last.$3, 300);
    expect(find.text('مسجد القريب'), findsOneWidget);
    expect(find.text('جامع البعيد'), findsNothing);
    expect(harness.appSettings.settings.mosqueRadius, 300);
  });

  group('with Google\'s maps', () {
    // Beside the map's near mosque, and one only Google knows.
    setUp(() {
      google.mosques = [
        googleMosqueAt(
          'ChIJnew',
          30.041,
          31.24,
          name: 'مسجد قوقل',
          address: 'شارع التحرير',
          attributions: const [(provider: 'دليل آخر', uri: null)],
        ),
        googleMosqueAt('ChIJnear', 30.0421, 31.24, name: 'مسجد القريب'),
      ];
    });

    testWidgets('lists Google\'s mosques with its name, each mosque once', (
      tester,
    ) async {
      await pump(tester);
      await revealOnPage(tester, find.text('مسجد القريب'));
      expect(find.text('مسجد قوقل'), findsOneWidget);
      expect(find.text('مسجد القريب'), findsOneWidget);
      // Each row is marked with the sources that have it, in no words.
      // Google alone, both, and the map alone.
      expect(_sources('مسجد قوقل'), (true, false));
      expect(_sources('مسجد القريب'), (true, true));
      expect(_sources('جامع البعيد'), (false, true));
      // Each mark is heard by name.
      expect(find.bySemanticsLabel(RegExp('من Google Maps')), findsWidgets);
      expect(find.bySemanticsLabel(RegExp('من OpenStreetMap')), findsWidgets);
      // The words stand once, after the list, never translated, on one line,
      // with whoever else Google names.
      final credit = find.text('Google Maps');
      await revealOnPage(tester, credit);
      expect(credit, findsOneWidget);
      expect(tester.widget<Text>(credit).maxLines, 1);
      expect(find.text('دليل آخر'), findsOneWidget);
      expect(
        find.text('بيانات الخريطة © المساهمون في OpenStreetMap'),
        findsOneWidget,
      );
      // Nothing is asked of one mosque until it is opened.
      expect(google.opened, isEmpty);
      await revealOnPage(tester, find.textContaining('وإلى Google Maps'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows the map\'s while Google is awaited, then merges', (
      tester,
    ) async {
      final hold = Completer<void>();
      google.hold = hold.future;
      source.byRadius = {
        500: [near],
      };
      await pump(tester, hold: Future.value());
      // Not settled: the loading bar runs while Google is awaited.
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(_sources('مسجد القريب'), (false, true));
      expect(find.byIcon(Icons.radar), findsNothing);
      expect(source.notesAsked, isEmpty);
      hold.complete();
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.radar), findsOneWidget);
      expect(source.notesAsked, hasLength(1));
      await revealOnPage(tester, find.text('مسجد القريب'));
      expect(_sources('مسجد القريب'), (true, true));
    });

    testWidgets('in English, the marks are heard by name', (tester) async {
      await pump(tester, locale: 'en');
      await revealOnPage(tester, find.text('مسجد القريب'));
      expect(_sources('مسجد القريب'), (true, true));
      expect(find.bySemanticsLabel(RegExp('From Google Maps')), findsWidgets);
      await revealOnPage(
        tester,
        find.text('Map data © OpenStreetMap contributors'),
      );
      expect(find.text('Google Maps'), findsOneWidget);
    });

    testWidgets('a place of Google\'s opens on Google\'s map only', (
      tester,
    ) async {
      await pump(tester);
      await revealOnPage(tester, find.text('مسجد قوقل'));
      await tester.tap(find.text('مسجد قوقل'));
      await tester.pumpAndSettle();
      // In the sheet too, without OpenStreetMap's name.
      final sheet = find.byType(MosqueSheet);
      Finder inSheet(String text) =>
          find.descendant(of: sheet, matching: find.text(text));
      expect(inSheet('Google Maps'), findsOneWidget);
      expect(inSheet('OpenStreetMap'), findsNothing);
      expect(google.opened, ['ChIJnew']);
      // With nothing known, nothing is said.
      expect(inSheet('عن المسجد'), findsNothing);
      // Nothing of Google's can be told to OpenStreetMap.
      expect(find.text('أضِف تفاصيل عن المسجد'), findsNothing);
      await tester.tap(find.text('الطريق سيرًا على الأقدام'));
      await tester.pump();
      await tester.tap(find.text('افتحه في خرائط Google'));
      await tester.pump();
      expect(links.opened, [
        AppConfig.directions(30.041, 31.24, driving: false, placeId: 'ChIJnew'),
        AppConfig.mapAt(30.041, 31.24, placeId: 'ChIJnew'),
      ]);
      expect(
        links.opened.last.toString(),
        'https://www.google.com/maps/search/?api=1&query=30.041%2C31.24'
        '&query_place_id=ChIJnew',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('details of a merged mosque are about the map\'s entry', (
      tester,
    ) async {
      await pump(tester);
      await revealOnPage(tester, find.text('مسجد القريب'));
      await tester.tap(find.text('مسجد القريب'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('أضِف تفاصيل عن المسجد'));
      await tester.pumpAndSettle();
      final send = find.widgetWithText(FilledButton, 'أرسِل');
      await tester.ensureVisible(send);
      await tester.pumpAndSettle();
      await tester.tap(send);
      await tester.pumpAndSettle();
      final report = source.reported.single;
      expect(report.existing!.id, 'node/1');
      expect((report.latitude, report.longitude), (30.042, 31.24));
    });

    testWidgets('each source says what it has under its own name', (
      tester,
    ) async {
      source.byRadius = {
        3000: [
          Mosque(
            id: near.id,
            latitude: near.latitude,
            longitude: near.longitude,
            names: near.names,
            facilities: const {MosqueFacility.toilets: true},
          ),
        ],
      };
      google.byPlace = {
        'ChIJnear': (
          facilities: const {MosqueFacility.toilets: false},
          attributions: const [],
        ),
      };
      await pump(tester);
      await revealOnPage(tester, find.text('مسجد القريب'));
      await tester.tap(find.text('مسجد القريب'));
      await tester.pumpAndSettle();
      expect(find.text('دورات مياه'), findsOneWidget);
      expect(find.text('دورات مياه: لا'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('دورات مياه')).dy,
        lessThan(tester.getTopLeft(find.text('دورات مياه: لا')).dy),
      );
      // A report is made of the person's own ticks: nothing of Google's.
      await tester.ensureVisible(find.text('أضِف تفاصيل عن المسجد'));
      await tester.tap(find.text('أضِف تفاصيل عن المسجد'));
      await tester.pumpAndSettle();
      final send = find.widgetWithText(FilledButton, 'أرسِل');
      await tester.ensureVisible(send);
      await tester.pumpAndSettle();
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(source.reported.single.facilities, isEmpty);
      expect(source.reported.single.existing!.googleFacilities, isEmpty);
    });

    testWidgets('a failed details request leaves the sheet as it was', (
      tester,
    ) async {
      google.detailsFailure = const GoogleUnavailable('HTTP 429');
      await pump(tester);
      await revealOnPage(tester, find.text('مسجد قوقل'));
      await tester.tap(find.text('مسجد قوقل'));
      await tester.pumpAndSettle();
      expect(find.text('افتحه في خرائط Google'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('without them, the list is OpenStreetMap\'s alone', (
      tester,
    ) async {
      await pump(tester, googleMaps: false);
      expect(google.asked, isEmpty);
      expect(find.text('مسجد قوقل'), findsNothing);
      expect(find.text('Google Maps'), findsNothing);
      await revealOnPage(tester, find.text('مسجد القريب'));
      await revealOnPage(tester, find.textContaining('OpenStreetMap المجانية'));
      expect(find.textContaining('خرائط Google'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('مسجد القريب'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('مسجد القريب'));
      await tester.pumpAndSettle();
      expect(find.text('افتحه في تطبيق الخرائط'), findsOneWidget);
    });

    testWidgets('failing, leaves the map\'s list and no error', (tester) async {
      google.failure = const MosqueSourceException('HTTP 403 ACCESS_DENIED');
      await pump(tester);
      await revealOnPage(tester, find.text('مسجد القريب'));
      expect(find.text('Google Maps'), findsNothing);
      expect(find.text('تعذّر جلب المساجد'), findsNothing);
    });

    for (final (name, size, scale, locale, dark) in [
      ('English, compact, large text', const Size(320, 640), 2.0, 'en', false),
      ('Arabic, dark, large text', const Size(390, 844), 2.0, 'ar', true),
      ('expanded', const Size(1200, 800), 1.0, 'en', true),
    ]) {
      testWidgets('its name fits: $name', (tester) async {
        await pump(
          tester,
          locale: locale,
          size: size,
          textScale: scale,
          theme: dark ? AppTheme.dark : AppTheme.light,
        );
        await revealOnPage(tester, find.text('Google Maps'));
        await tester.scrollUntilVisible(
          find.text('مسجد قوقل'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('مسجد قوقل'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the map of the add page', () {
    Future<FakeLocationSource> openAdd(
      WidgetTester tester, {
      PrayerPlace? at,
      LocationProblem problem = LocationProblem.none,
      Size size = const Size(390, 844),
      String locale = 'ar',
      double textScale = 1,
      ThemeData? theme,
    }) async {
      final location = FakeLocationSource(requestResult: at)
        ..blocking = problem;
      await pump(
        tester,
        location: location,
        size: size,
        locale: locale,
        textScale: textScale,
        theme: theme,
      );
      await tester.tap(find.text('أضِف مسجدًا ناقصًا'));
      await tester.pumpAndSettle();
      return location;
    }

    Future<void> sendNamed(WidgetTester tester) async {
      await tester.enterText(find.byType(TextField).first, 'مسجد');
      await tester.pump();
      final send = find.widgetWithText(FilledButton, 'أرسِل');
      await tester.ensureVisible(send);
      await tester.pumpAndSettle();
      await tester.tap(send);
      await tester.pumpAndSettle();
    }

    testWidgets('my location moves the pin, asking only when tapped', (
      tester,
    ) async {
      final location = await openAdd(tester, at: PrayerPlace(30.1, 31.3));
      expect(location.requests, 0);
      await tester.tap(find.byTooltip('موقعي'));
      await tester.pumpAndSettle();
      expect(location.requests, 1);
      await sendNamed(tester);
      final report = source.reported.single;
      expect((report.latitude, report.longitude), (30.1, 31.3));
    });

    testWidgets('a refused location is said, and the pin stays', (
      tester,
    ) async {
      final location = await openAdd(tester, problem: LocationProblem.denied);
      await tester.tap(find.byTooltip('موقعي'));
      await tester.pumpAndSettle();
      expect(location.requests, 1);
      // Said in a dialog, with the way to put it right.
      expect(find.byType(AppPrompt), findsOneWidget);
      expect(find.textContaining('لازم تسمح للتطبيق'), findsOneWidget);
      await tester.tap(find.text('لاحقًا'));
      await tester.pumpAndSettle();
      await sendNamed(tester);
      final report = source.reported.single;
      expect((report.latitude, report.longitude), (30.04, 31.24));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the full page takes the pin back to the form', (tester) async {
      await openAdd(tester);
      await tester.tap(find.byTooltip('افتح الخريطة في صفحة كاملة'));
      await tester.pumpAndSettle();
      expect(find.byType(MosqueMapPage), findsOneWidget);
      maps.pan(const LatLng(30.2, 31.4));
      await tester.pumpAndSettle();
      await tester.tap(find.text('استخدم هذا المكان'));
      await tester.pumpAndSettle();
      expect(find.byType(MosqueMapPage), findsNothing);
      await sendNamed(tester);
      final report = source.reported.single;
      expect((report.latitude, report.longitude), (30.2, 31.4));
    });

    testWidgets('the full page leaves the pin alone without confirming', (
      tester,
    ) async {
      await openAdd(tester);
      await tester.tap(find.byTooltip('افتح الخريطة في صفحة كاملة'));
      await tester.pumpAndSettle();
      maps.pan(const LatLng(30.2, 31.4));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(MosqueMapPage))).pop();
      await tester.pumpAndSettle();
      await sendNamed(tester);
      final report = source.reported.single;
      expect((report.latitude, report.longitude), (30.04, 31.24));
    });

    testWidgets('the full page can read my location too', (tester) async {
      await openAdd(tester, at: PrayerPlace(30.3, 31.5));
      await tester.tap(find.byTooltip('افتح الخريطة في صفحة كاملة'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('موقعي'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('استخدم هذا المكان'));
      await tester.pumpAndSettle();
      await sendNamed(tester);
      final report = source.reported.single;
      expect((report.latitude, report.longitude), (30.3, 31.5));
    });

    for (final (name, size, scale, locale, dark) in [
      ('English, compact', const Size(320, 640), 1.0, 'en', false),
      ('Arabic, dark, large text', const Size(390, 844), 2.0, 'ar', true),
      ('medium', const Size(700, 1000), 1.0, 'ar', false),
      ('expanded', const Size(1200, 800), 1.0, 'en', true),
    ]) {
      testWidgets('fits: $name', (tester) async {
        await pump(
          tester,
          locale: locale,
          size: size,
          textScale: scale,
          theme: dark ? AppTheme.dark : AppTheme.light,
        );
        final add = find.text(
          locale == 'en' ? 'Add a missing mosque' : 'أضِف مسجدًا ناقصًا',
        );
        // Large text pushes the tile below the place card's buttons.
        await revealOnPage(tester, add);
        await tester.tap(add);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(
          find.byTooltip(
            locale == 'en'
                ? 'Open the map full screen'
                : 'افتح الخريطة في صفحة كاملة',
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(MosqueMapPage), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  for (final (name, size, scale, locale, dark) in [
    ('English, compact', const Size(320, 640), 1.0, 'en', false),
    ('Arabic, dark, large text', const Size(390, 844), 2.0, 'ar', true),
    ('medium', const Size(700, 1000), 1.0, 'ar', false),
    ('expanded', const Size(1200, 800), 1.0, 'en', true),
  ]) {
    testWidgets('fits: $name', (tester) async {
      await pump(
        tester,
        locale: locale,
        size: size,
        textScale: scale,
        theme: dark ? AppTheme.dark : AppTheme.light,
      );
      expect(tester.takeException(), isNull);
      expect(
        find.text(locale == 'en' ? 'Nearest mosque' : 'أقرب مسجد'),
        findsOneWidget,
      );
      await revealOnPage(tester, find.text('مسجد القريب'));
      await tester.tap(find.text('مسجد القريب'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}

/// A source whose searches wait for [_gate].
class _SlowSource extends FakeMosqueSource {
  _SlowSource(this._gate);

  final Future<void> _gate;

  @override
  Future<MosquesFound> around(
    double latitude,
    double longitude,
    int radius,
  ) async {
    await _gate;
    return super.around(latitude, longitude, radius);
  }
}
