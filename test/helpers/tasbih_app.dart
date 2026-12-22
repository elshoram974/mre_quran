import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/config/store_links.dart';
import 'package:mre_quran/core/features/app_feature.dart';
import 'package:mre_quran/core/features/features_provider.dart';
import 'package:mre_quran/core/haptics/haptics.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/sharing/sharer.dart';
import 'package:mre_quran/core/sounds/count_sounds.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/adhkar/application/adhkar_providers.dart';
import 'package:mre_quran/features/adhkar/domain/adhkar_collection.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/features/tasbih/application/tasbih_providers.dart';
import 'package:mre_quran/features/tasbih/data/tasbih_repository.dart';
import 'package:mre_quran/features/tasbih/domain/tasbih_state.dart';
import 'package:mre_quran/features/tasbih/presentation/tasbih_page.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import 'adhkar_fixtures.dart';
import 'arbaeen_app.dart' show RecordingSharer;
import 'memory_settings_repository.dart';
import 'recording_count_sounds.dart';

/// The tasbih kept in memory.
class MemoryTasbihRepository implements TasbihRepository {
  /// Starts with [state].
  MemoryTasbihRepository([this.state = const TasbihState()]);

  /// What was last saved.
  TasbihState state;

  /// How many times it was saved.
  int saves = 0;

  /// When set, the saved state is read only once it completes.
  Completer<void>? hold;

  @override
  Future<TasbihState> load() async {
    await hold?.future;
    return state;
  }

  @override
  Future<void> save(TasbihState state) async {
    saves++;
    this.state = state;
  }
}

/// Notes the feedback asked for.
class RecordingHaptics implements HapticsBackend {
  /// What was asked, in order.
  final List<String> calls = [];

  @override
  Future<bool> isSupported() async => true;

  @override
  Future<void> tick() async => calls.add('tick');

  @override
  Future<void> step() async => calls.add('step');

  @override
  Future<void> celebrate() async => calls.add('celebrate');
}

/// What a test of the tasbih holds on to.
class TasbihHarness {
  /// Creates the harness.
  TasbihHarness(
    this.repository,
    this.haptics,
    this.sounds,
    this.sharer,
    this.container,
  );

  /// What is kept on the phone.
  final MemoryTasbihRepository repository;

  /// The feedback asked for.
  final RecordingHaptics haptics;

  /// The counting sounds asked for.
  final RecordingCountSounds sounds;

  /// What was shared.
  final RecordingSharer sharer;

  /// The app's providers.
  final ProviderContainer container;
}

/// Pumps the tasbih page on 2026-12-21 at 09:00, with the fixture adhkar.
Future<TasbihHarness> pumpTasbih(
  WidgetTester tester, {
  MemoryTasbihRepository? repository,
  String locale = 'ar',
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeData? theme,
  bool disableAnimations = false,
  List<StoreLink> stores = const [],
  Features? features,
  DateTime? now,
  AdhkarCatalog? catalog,
  List<Override> overrides = const [],
  bool settle = true,
  bool countingSounds = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final haptics = RecordingHaptics();
  final original = Haptics.backend;
  Haptics.backend = haptics;
  Haptics.enabled = true;
  addTearDown(() => Haptics.backend = original);
  final sounds = RecordingCountSounds();
  final originalSounds = CountSounds.backend;
  CountSounds.backend = sounds;
  CountSounds.enabled = countingSounds;
  addTearDown(() {
    CountSounds.backend = originalSounds;
    CountSounds.enabled = false;
  });
  final memory = repository ?? MemoryTasbihRepository();
  final sharer = RecordingSharer();
  final settings = MemorySettingsRepository()
    ..settings = AppSettings(
      localeCode: locale,
      countingSounds: countingSounds,
    );
  final container = ProviderContainer(
    overrides: [
      tasbihRepositoryProvider.overrideWithValue(memory),
      sharerProvider.overrideWithValue(sharer),
      storeLinksProvider.overrideWithValue(stores),
      settingsRepositoryProvider.overrideWithValue(settings),
      adhkarSourceProvider.overrideWithValue(
        FakeAdhkarSource(catalog ?? fixtureCatalog()),
      ),
      clockProvider.overrideWithValue(() => now ?? DateTime(2026, 12, 21, 9)),
      if (features != null) initialFeaturesProvider.overrideWithValue(features),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: Locale(locale),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: theme ?? AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: disableAnimations,
          ),
          child: child!,
        ),
        home: const TasbihPage(),
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
  return TasbihHarness(memory, haptics, sounds, sharer, container);
}
