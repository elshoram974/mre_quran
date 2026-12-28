import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/sharing/sharer.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/arbaeen/application/arbaeen_providers.dart';
import 'package:mre_quran/features/arbaeen/data/arbaeen_repository.dart';
import 'package:mre_quran/features/arbaeen/data/arbaeen_source.dart';
import 'package:mre_quran/features/arbaeen/domain/arbaeen.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import 'memory_settings_repository.dart';

/// Reads the bundled book from the disk, in the test's own isolate: a widget
/// test does not wait for another one.
class _DiskSource extends ArbaeenSource {
  @override
  Future<ArbaeenBook> load() async =>
      ArbaeenSource.decode(File(ArbaeenSource.assetPath).readAsBytesSync());
}

/// Progress kept in memory.
class MemoryArbaeen implements ArbaeenRepository {
  /// Starts with [progress].
  MemoryArbaeen([this.progress = const ArbaeenProgress()]);

  /// What was last saved.
  ArbaeenProgress progress;

  @override
  Future<ArbaeenProgress> load() async => progress;

  @override
  Future<void> save(ArbaeenProgress progress) async => this.progress = progress;
}

/// Records what is shared.
class RecordingSharer implements Sharer {
  /// The texts shared, in order.
  final List<String> texts = [];

  @override
  Future<void> shareVideos(List<String> paths) async {}

  @override
  Future<void> shareVideo(String path) async {}

  @override
  Future<void> shareAudio(String path) async {}

  @override
  Future<void> shareText(String text) async => texts.add(text);

  @override
  Future<void> shareImages(List<SharedImage> images, {String? text}) async {}
}

/// Pumps the forty hadith under the Tools tab's routes, over the real book. It
/// opens at [at], the list unless said, at 09:00 on 2026-12-17 unless [now]
/// says another time.
Future<MemoryArbaeen> pumpArbaeen(
  WidgetTester tester, {
  String? at,
  String locale = 'ar',
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeData? theme,
  MemoryArbaeen? repository,
  RecordingSharer? sharer,
  DateTime? now,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final memory = repository ?? MemoryArbaeen();
  final router = GoRouter(
    initialLocation: at ?? AppRoute.arbaeen.path,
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
        arbaeenSourceProvider.overrideWithValue(_DiskSource()),
        arbaeenRepositoryProvider.overrideWithValue(memory),
        clockProvider.overrideWithValue(() => now ?? DateTime(2026, 12, 17, 9)),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
        if (sharer != null) sharerProvider.overrideWithValue(sharer),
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
  return memory;
}
