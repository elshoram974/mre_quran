import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/adhkar/application/adhkar_providers.dart';
import 'package:mre_quran/features/adhkar/domain/adhkar_collection.dart';
import 'package:mre_quran/features/prayer_guide/application/prayer_guide_providers.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import 'adhkar_fixtures.dart';
import 'fake_prayer_guide_source.dart';
import 'fake_quran_metadata_source.dart';
import 'fake_quran_text_source.dart';
import 'memory_settings_repository.dart';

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

/// Pumps the prayer section of the Tools tab with the app's own routes under
/// it: the guide's search, its table, and its topics. [readingFontScale] is
/// the size kept for the words the person reads. With [at] that page opens
/// instead. With [hold] the guide is read only once it completes, and the page
/// is pumped once, unsettled.
Future<void> pumpPrayerGuide(
  WidgetTester tester, {
  String locale = 'ar',
  Size size = const Size(390, 844),
  double textScale = 1,
  double readingFontScale = 1,
  ThemeData? theme,
  String? at,
  Future<void>? hold,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final router = GoRouter(
    initialLocation: at ?? AppRoute.prayerGuide.path,
    routes: [
      GoRoute(
        path: AppRoute.tools.path,
        builder: (_, _) => const SizedBox.shrink(),
        routes: toolsRoutes(),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prayerGuideSourceProvider.overrideWithValue(
          FakePrayerGuideSource(hold),
        ),
        adhkarSourceProvider.overrideWithValue(FakeAdhkarSource(_adhkar())),
        quranMetadataSourceProvider.overrideWithValue(
          FakeQuranMetadataSource(),
        ),
        quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository()
            ..settings = MemorySettingsRepository().settings.copyWith(
              adhkarFontScale: readingFontScale,
            ),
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
  if (hold != null) {
    await tester.pump();
  } else {
    await tester.pumpAndSettle();
  }
}
