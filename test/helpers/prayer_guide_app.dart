import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/adhkar/application/adhkar_providers.dart';
import 'package:mre_quran/features/adhkar/domain/adhkar_collection.dart';
import 'package:mre_quran/features/prayer_guide/application/prayer_guide_providers.dart';
import 'package:mre_quran/features/prayer_guide/data/prayer_guide_source.dart';
import 'package:mre_quran/features/prayer_guide/domain/prayer_guide.dart';
import 'package:mre_quran/features/prayer_guide/presentation/prayer_guide_page.dart';
import 'package:mre_quran/features/prayer_guide/presentation/prayer_guide_routes.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import 'adhkar_fixtures.dart';
import 'fake_quran_metadata_source.dart';
import 'fake_quran_text_source.dart';
import 'memory_settings_repository.dart';

/// Serves the bundled guide, checked, without an isolate.
class FakePrayerGuideSource extends PrayerGuideSource {
  @override
  Future<PrayerGuide> load() async => PrayerGuideSource.decode(
    File(PrayerGuideSource.assetPath).readAsBytesSync(),
  );
}

/// The istikhara dua's list, as the adhkar name it.
const String kIstikharaList = 'دعاء صلاة الاستخارة';

/// The fixture adhkar plus the istikhara list the guide links to.
AdhkarCatalog _adhkar() {
  final base = fixtureCatalogWithPrayer();
  return AdhkarCatalog([
    ...base.collections,
    AdhkarCollection(
      id: 'hisn_28',
      titles: const {'ar': kIstikharaList, 'en': 'Istikhara'},
      icon: AdhkarIcon.generic,
      group: kPrayer,
      entries: [dhikr(1)],
    ),
  ], groups: base.groups);
}

/// Pumps [PrayerGuidePage] with its pages nested under it, as the app's
/// router nests them.
Future<void> pumpPrayerGuide(
  WidgetTester tester, {
  String locale = 'ar',
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeData? theme,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final router = GoRouter(
    initialLocation: '/guide',
    routes: [
      GoRoute(
        path: '/guide',
        builder: (_, _) => const PrayerGuidePage(),
        routes: prayerGuideRoutes(
          page: (context, state, child) =>
              MaterialPage<void>(key: state.pageKey, child: child),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prayerGuideSourceProvider.overrideWithValue(FakePrayerGuideSource()),
        adhkarSourceProvider.overrideWithValue(FakeAdhkarSource(_adhkar())),
        quranMetadataSourceProvider.overrideWithValue(
          FakeQuranMetadataSource(),
        ),
        quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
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
}
