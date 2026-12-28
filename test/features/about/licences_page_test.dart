import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/features/about/presentation/licences_page.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/core/widgets/app_shimmer.dart';
import 'package:mre_quran/features/adhan/data/adhan_catalog.dart';
import 'package:mre_quran/features/adhan/domain/adhan_voice.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  // The version comes from the platform (pubspec.yaml's, through the build).
  setUp(
    () => PackageInfo.setMockInitialValues(
      appName: 'Mushafi',
      packageName: 'net.mrecode.mre_quran',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    ),
  );

  final voices = parseAdhanCatalog(
    File('assets/adhan/voices.json').readAsStringSync(),
  );

  Future<void> pump(
    WidgetTester tester, {
    String locale = 'ar',
    ThemeData? theme,
    double textScale = 1,
    Size size = const Size(390, 844),
    AdhanCatalogSource? catalogue,
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // The bundled catalogue, read at once: an asset read is real I/O,
          // which a test's clock does not wait for.
          adhanCatalogSourceProvider.overrideWithValue(
            catalogue ?? (_Catalogue()..reading.complete(voices)),
          ),
        ],
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          locale: Locale(locale),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const LicencesPage(),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  testWidgets('the page is drawn at once while the recordings are read', (
    tester,
  ) async {
    final source = _Catalogue();
    await pump(
      tester,
      size: const Size(390, 9000),
      catalogue: source,
      settle: false,
    );
    // Every source the app knows is there at once; no skeleton.
    expect(find.byType(AppShimmer), findsNothing);
    expect(find.text('تعذّرت قراءة قائمة التسجيلات.'), findsNothing);
    expect(find.textContaining(voices.first.sourceUrl), findsNothing);
    final libraries = find.byIcon(Icons.description_outlined);
    expect(libraries, findsOneWidget);
    // A wait worth mentioning: the bar says so.
    await tester.pump(AppTokens.loaderDelay);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    source.reading.complete(voices);
    await tester.pumpAndSettle();
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.textContaining(voices.first.sourceUrl), findsWidgets);
  });

  testWidgets('says when the list of recordings cannot be read, with a retry', (
    tester,
  ) async {
    final source = _Catalogue()..fails = true;
    await pump(tester, size: const Size(390, 9000), catalogue: source);
    expect(find.text('تعذّرت قراءة قائمة التسجيلات.'), findsOneWidget);
    source
      ..fails = false
      ..reading.complete(voices);
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('تعذّرت قراءة قائمة التسجيلات.'), findsNothing);
    expect(find.textContaining(voices.first.sourceUrl), findsWidgets);
  });

  testWidgets('names every source, every adhan recording with its source '
      'and licence, and the libraries', (tester) async {
    // Tall enough to build every card at once.
    await pump(tester, size: const Size(390, 9000));
    final all = [
      for (final text in tester.widgetList<Text>(
        find.byType(Text, skipOffstage: false),
      ))
        text.data ?? '',
    ].join('\n');
    for (final words in [
      'tanzil.net',
      'everyayah.com',
      'mp3quran.net',
      'qurancomplex.gov.sa',
      'quran.ws',
      'ملفات المطوّرين',
      'Seen-Arabic',
      'hadith-api',
      'adhan',
      'World Magnetic Model',
      'ncei.noaa.gov/products/world-magnetic-model',
      'Material Icons',
    ]) {
      expect(all, contains(words), reason: words);
    }
    for (final voice in voices) {
      expect(all, contains(voice.title('ar')), reason: voice.id);
      expect(all, contains(voice.sourceUrl), reason: voice.id);
    }
    expect(all, contains('الشعراوي'));
    // Nothing is said of a permission, neither asked nor given.
    for (final words in ['منشور للاستخدام العام', 'Permission', 'إذن']) {
      expect(all, isNot(contains(words)), reason: words);
    }
    expect(find.text('تراخيص المكتبات البرمجية'), findsOneWidget);
    // A licence or the publisher's terms are named on a tag.
    expect(find.text('CC BY 3.0'), findsOneWidget);
    expect(find.text('بشروط الناشر'), findsWidgets);
    // The Quran font's, and the fonts to write with on a video.
    expect(find.text('OFL 1.1'), findsNWidgets(2));
    // The magnetic model is US Government material: the notice says so.
    expect(find.text('ملك عام'), findsOneWidget);
    expect(all, contains('حكومة الولايات المتحدة'));
  });

  for (final (name, locale, theme, scale) in [
    ('English', 'en', null, 1.0),
    ('dark', 'ar', AppTheme.dark, 1.0),
    ('large text', 'ar', null, 2.0),
  ]) {
    testWidgets('lays out without overflow: $name', (tester) async {
      await pump(tester, locale: locale, theme: theme, textScale: scale);
      expect(tester.takeException(), isNull);
    });
  }
}

/// A catalogue read when the test says, or that cannot be read.
class _Catalogue implements AdhanCatalogSource {
  final reading = Completer<List<AdhanVoice>>();
  bool fails = false;

  @override
  Future<List<AdhanVoice>> load() async {
    if (fails) throw const FileSystemException('unreadable');
    return reading.future;
  }
}
