import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/links/link_opener.dart';
import 'package:mre_quran/core/remote_config/rating_prompt_config.dart';
import 'package:mre_quran/core/remote_config/remote_values.dart';
import 'package:mre_quran/core/remote_config/remote_values_provider.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/rating/application/rating_providers.dart';
import 'package:mre_quran/features/rating/domain/rating_state.dart';
import 'package:mre_quran/features/rating/presentation/rating_prompt_card.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import 'memory_rating_repository.dart';

/// Opens nothing; notes what it was asked, and says [result].
class RecordingLinks implements LinkOpener {
  /// Answers [result] to every address.
  RecordingLinks({this.result = true});

  /// What each [open] says.
  bool result;

  /// The addresses asked for, in order.
  final List<Uri> opened = [];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return result;
  }
}

/// A player that is as the test says, whatever the engine.
class StubRecitation extends RecitationController {
  /// Creates a player in [initial].
  StubRecitation(this.initial);

  /// Its state while the test runs.
  final RecitationStatus initial;

  @override
  RecitationState build() => RecitationState(status: initial);
}

/// Remote Config saying [values].
class FakeRemote implements RemoteConfigSource {
  /// Says [values].
  const FakeRemote(this.values);

  /// What it says.
  final RemoteValues values;

  @override
  Future<void> start(void Function(RemoteValues values) onValues) async =>
      onValues(values);
}

/// What a test of the rating card holds on to.
class RatingHarness {
  /// Creates the harness.
  RatingHarness(this.repository, this.links, this.container);

  /// What is kept on the phone.
  final MemoryRatingRepository repository;

  /// The store addresses asked to be opened.
  final RecordingLinks links;

  /// The app's providers.
  final ProviderContainer container;
}

/// Pumps the rating card on its own, as a person who has opened the app
/// [opens] times (this open counts) on 2026-12-21.
Future<RatingHarness> pumpRatingCard(
  WidgetTester tester, {
  int opens = 10,
  RatingState? saved,
  RatingPromptConfig config = const RatingPromptConfig(),
  AppStore store = AppStore.google,
  RecitationStatus recitation = RecitationStatus.idle,
  RecordingLinks? links,
  MemoryRatingRepository? repository,
  String locale = 'ar',
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeData? theme,
  bool disableAnimations = false,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final memory =
      repository ??
      MemoryRatingRepository(saved ?? RatingState(opens: opens - 1));
  final opener = links ?? RecordingLinks();
  final container = ProviderContainer(
    overrides: [
      ratingRepositoryProvider.overrideWithValue(memory),
      linkOpenerProvider.overrideWithValue(opener),
      appStoreProvider.overrideWith((ref) async => store),
      remoteConfigSourceProvider.overrideWithValue(
        FakeRemote(RemoteValues(ratingPrompt: config, received: true)),
      ),
      recitationControllerProvider.overrideWith(
        () => StubRecitation(recitation),
      ),
      clockProvider.overrideWithValue(() => DateTime(2026, 12, 21, 9)),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  // What an app does as it starts: it counts this open.
  container.listen(ratingProvider, (_, _) {});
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
        home: const Scaffold(
          body: SingleChildScrollView(child: RatingPromptCard()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return RatingHarness(memory, opener, container);
}
