import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/config/app_config.dart';
import 'package:mre_quran/core/links/link_opener.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/mosques/application/mosque_providers.dart';
import 'package:mre_quran/features/mosques/data/mosque_source.dart';
import 'package:mre_quran/features/mosques/presentation/mosque_add_page.dart';
import 'package:mre_quran/features/mosques/presentation/mosques_page.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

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

void main() {
  late FakeMosqueSource source;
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
        1000: [far, near, unnamed],
      };
    links = _Links();
    maps = FakeMaps();
    GoogleMapsFlutterPlatform.instance = maps;
  });

  Future<void> pump(
    WidgetTester tester, {
    String locale = 'ar',
    Size size = const Size(390, 844),
    double textScale = 1,
    ThemeData? theme,
  }) => pumpPrayerPage(
    tester,
    home: const MosquesPage(),
    locale: locale,
    size: size,
    textScale: textScale,
    theme: theme,
    overrides: [
      mosqueSourceProvider.overrideWithValue(source),
      linkOpenerProvider.overrideWithValue(links),
    ],
    routes: [
      GoRoute(
        path: AppRoute.mosqueAdd.path,
        builder: (_, _) => const MosqueAddPage(),
      ),
    ],
  );

  testWidgets('lists the mosques nearest first, around the prayer place', (
    tester,
  ) async {
    await pump(tester);
    expect(source.asked.single, (30.04, 31.24, 1000));
    final nearAt = tester.getTopLeft(find.text('مسجد القريب')).dy;
    final unnamedAt = tester.getTopLeft(find.text('مسجد')).dy;
    final farAt = tester.getTopLeft(find.text('جامع البعيد')).dy;
    expect(nearAt, lessThan(unnamedAt));
    expect(unnamedAt, lessThan(farAt));
    // 222 m, rounded to ten, in the app's digits, with the address.
    expect(find.text('٢٢٠ م · شارع النيل'), findsOneWidget);
    // A kilometre and more is told in kilometres.
    expect(find.text('١.١ كم'), findsOneWidget);
    expect(find.textContaining('OpenStreetMap'), findsWidgets);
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
    await tester.tap(find.text('اعرضه على الخريطة'));
    await tester.pump();
    expect(links.opened, [
      AppConfig.directions(30.042, 31.24, driving: false),
      AppConfig.directions(30.042, 31.24, driving: true),
      AppConfig.mapAt(30.042, 31.24),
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
    expect(source.asked.map((asked) => asked.$3), [1000, 3000]);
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
    await revealOnPage(tester, find.text('أضِف مسجدًا ناقصًا'));
    await tester.tap(find.text('أضِف مسجدًا ناقصًا'));
    await tester.pumpAndSettle();
    final send = find.widgetWithText(FilledButton, 'أرسِل');
    // Nothing to send without a name.
    expect(tester.widget<FilledButton>(send).onPressed, isNull);
    maps.pan(const LatLng(30.0411, 31.2422));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'مسجد الرحمة');
    await tester.pump();
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(source.reported, [(30.0411, 31.2422, 'مسجد الرحمة')]);
    // Back on the list, with thanks.
    expect(find.byType(MosquesPage), findsOneWidget);
    expect(find.textContaining('شكرًا لك'), findsOneWidget);
  });

  testWidgets('offers OpenStreetMap itself when the report is not sent', (
    tester,
  ) async {
    source.reportFailure = const MosqueSourceException('HTTP 500');
    await pump(tester);
    await revealOnPage(tester, find.text('أضِف مسجدًا ناقصًا'));
    await tester.tap(find.text('أضِف مسجدًا ناقصًا'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'مسجد');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'أرسِل'));
    await tester.pumpAndSettle();
    expect(source.reported, isEmpty);
    await tester.tap(find.text('افتح موقع OpenStreetMap'));
    await tester.pump();
    expect(links.opened.single, AppConfig.osmNewNote(30.04, 31.24));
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
