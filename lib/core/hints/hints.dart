import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../time/ticking_clock.dart';

/// The hints the app offers once it is the right moment, each in a sheet.
enum AppHint {
  /// Before the first permission request: what is asked for, and why.
  permissions,

  /// Once prayer alerts are on: hear the adhan now, before the first prayer.
  tryAdhan,

  /// An invitation to configure prayer alerts and the adhan.
  configureAdhan,

  /// Explain why prayer alerts need exact alarms when first enabled.
  exactPrayerTiming,

  /// After the adhan was tried: put the prayer times on the home screen.
  /// Put off, it comes back a week later.
  tryWidgets(restDays: 7),

  /// Download the printed Mushaf: it is saved page by page as it is read, and
  /// without the rest the typeset text stands in offline.
  printedMushaf;

  const AppHint({this.restDays = 0});

  /// How many days it stays away after it was shown; 0 for a hint that may
  /// come again the next time the app is opened.
  final int restDays;
}

/// Remembers the hints the person asked never to see again.
abstract interface class HintsRepository {
  /// The hints turned off for good.
  Future<Set<AppHint>> dismissed();

  /// Turns [hint] off for good.
  Future<void> dismiss(AppHint hint);

  /// When [hint], one that rests, was last shown; null if it never was.
  Future<DateTime?> shownAt(AppHint hint);

  /// Keeps [at] as the last time [hint] was shown.
  Future<void> markShown(AppHint hint, DateTime at);
}

/// [HintsRepository] in the app's preferences.
class LocalHintsRepository implements HintsRepository {
  /// Creates the repository over [preferences].
  LocalHintsRepository(this._preferences);

  final SharedPreferencesAsync _preferences;
  static const String _key = 'hints.dismissed';
  static const String _shownPrefix = 'hints.shownAt.';

  @override
  Future<Set<AppHint>> dismissed() async {
    final names = await _preferences.getStringList(_key) ?? const [];
    return {
      for (final hint in AppHint.values)
        if (names.contains(hint.name)) hint,
    };
  }

  @override
  Future<void> dismiss(AppHint hint) async {
    final names = {...?await _preferences.getStringList(_key), hint.name};
    await _preferences.setStringList(_key, names.toList());
  }

  @override
  Future<DateTime?> shownAt(AppHint hint) async => DateTime.tryParse(
    await _preferences.getString('$_shownPrefix${hint.name}') ?? '',
  );

  @override
  Future<void> markShown(AppHint hint, DateTime at) =>
      _preferences.setString('$_shownPrefix${hint.name}', at.toIso8601String());
}

/// Provides the store. Tests override it.
final hintsRepositoryProvider = Provider<HintsRepository>(
  (ref) => LocalHintsRepository(SharedPreferencesAsync()),
);

/// Which hints may still be shown.
@immutable
class HintsState {
  /// Creates the state.
  const HintsState({required this.dismissed, required this.shown});

  /// Turned off for good.
  final Set<AppHint> dismissed;

  /// Already shown since the app started: a hint comes at most once a run.
  final Set<AppHint> shown;

  /// Whether [hint] may be shown now.
  bool allows(AppHint hint) =>
      !dismissed.contains(hint) && !shown.contains(hint);
}

/// The hints that may still be shown, and the person's answers.
final hintsProvider = AsyncNotifierProvider<HintsNotifier, HintsState>(
  HintsNotifier.new,
);

/// Owns [hintsProvider].
class HintsNotifier extends AsyncNotifier<HintsState> {
  @override
  Future<HintsState> build() async {
    Set<AppHint> dismissed;
    try {
      dismissed = await ref.read(hintsRepositoryProvider).dismissed();
    } on Object {
      // Unreadable: every hint may come, once a run as always.
      dismissed = const {};
    }
    return HintsState(dismissed: dismissed, shown: const {});
  }

  /// Takes [hint] for showing now: true when it may be shown, and from then
  /// on it is not shown again this run. With [again] having been shown this
  /// run does not stop it. A hint that rests ([AppHint.restDays]) is not
  /// taken until its days have passed, in this run or a later one.
  Future<bool> take(AppHint hint, {bool again = false}) async {
    final current = await future;
    if (current.dismissed.contains(hint) ||
        (!again && current.shown.contains(hint))) {
      return false;
    }
    // Before anything is awaited, so a second asker does not show it too.
    state = AsyncData(
      HintsState(dismissed: current.dismissed, shown: {...current.shown, hint}),
    );
    return hint.restDays == 0 || await _rested(hint);
  }

  /// Whether [hint] has been away long enough, keeping today if so.
  Future<bool> _rested(AppHint hint) async {
    final repository = ref.read(hintsRepositoryProvider);
    final now = ref.read(clockProvider)();
    try {
      final last = await repository.shownAt(hint);
      if (last != null) {
        // Days on the calendar. A clock set back to before it was shown does
        // not hold the hint away.
        final days = DateTime.utc(
          now.year,
          now.month,
          now.day,
        ).difference(DateTime.utc(last.year, last.month, last.day)).inDays;
        if (days >= 0 && days < hint.restDays) return false;
      }
      await repository.markShown(hint, now);
    } on Object {
      // Unreadable: it comes once a run, as the other hints do.
    }
    return true;
  }

  /// Turns [hint] off for good.
  Future<void> dismiss(AppHint hint) async {
    final current = await future;
    state = AsyncData(
      HintsState(dismissed: {...current.dismissed, hint}, shown: current.shown),
    );
    await ref.read(hintsRepositoryProvider).dismiss(hint);
  }
}
