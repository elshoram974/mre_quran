import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/remote_config/remote_values_provider.dart';
import '../../../core/time/day_key.dart';
import '../../../core/time/ticking_clock.dart';
import '../../recitation/application/recitation_controller.dart';
import '../data/rating_repository.dart';
import '../domain/rating_state.dart';
import 'store_rating.dart';

/// Keeps the rating state on the device. Tests override it.
final ratingRepositoryProvider = Provider<RatingRepository>(
  (ref) => LocalRatingRepository(SharedPreferencesAsync()),
);

/// What is remembered about asking to be rated, and what has happened to the
/// card in this run of the app.
@immutable
class RatingSession {
  /// Creates the session.
  const RatingSession(
    this.saved, {
    this.displayed = false,
    this.answered = false,
  });

  /// What is kept on the device.
  final RatingState saved;

  /// Whether the card has been shown in this run, and so counted.
  final bool displayed;

  /// Whether the person answered it in this run (rate, not now, never).
  final bool answered;

  /// A copy with the given fields changed.
  RatingSession copyWith({
    RatingState? saved,
    bool? displayed,
    bool? answered,
  }) => RatingSession(
    saved ?? this.saved,
    displayed: displayed ?? this.displayed,
    answered: answered ?? this.answered,
  );
}

/// The rating card's state. Reading it counts one more open of the app, so the
/// app reads it once as it starts.
final ratingProvider = AsyncNotifierProvider<RatingNotifier, RatingSession>(
  RatingNotifier.new,
);

/// Owns [ratingProvider].
class RatingNotifier extends AsyncNotifier<RatingSession> {
  RatingRepository get _repository => ref.read(ratingRepositoryProvider);

  String get _today => dayKey(ref.read(clockProvider)());

  @override
  Future<RatingSession> build() async {
    final saved = (await _repository.load()).steadiedAt(_today);
    final counted = saved.copyWith(opens: saved.opens + 1);
    unawaited(_repository.save(counted));
    return RatingSession(counted);
  }

  void _update(RatingSession next) {
    state = AsyncData(next);
    unawaited(_repository.save(next.saved));
  }

  /// The card has been put on screen: that counts as a showing, so closing the
  /// app without answering still puts the next one off.
  void displayed() {
    final session = state.value;
    if (session == null || session.displayed) return;
    _update(
      session.copyWith(
        displayed: true,
        saved: session.saved.copyWith(
          shown: session.saved.shown + 1,
          lastShown: _today,
        ),
      ),
    );
  }

  /// The person went to rate: never asked again. Waits for the saved state to
  /// be read if it is not yet (the settings row can be pressed before the card
  /// ever asked for it).
  Future<void> rated() async {
    final AsyncValue<RatingSession> now = state;
    final RatingSession session;
    try {
      session = now.value ?? await future;
    } on Object {
      return;
    }
    if (!ref.mounted) return;
    _update(
      session.copyWith(
        answered: true,
        saved: session.saved.copyWith(rated: true),
      ),
    );
  }

  /// «Not now»: the card goes, and comes back after the days it waits.
  void later() {
    final session = state.value;
    if (session == null) return;
    state = AsyncData(session.copyWith(answered: true));
  }

  /// «Never»: not asked again.
  void never() {
    final session = state.value;
    if (session == null) return;
    _update(
      session.copyWith(
        answered: true,
        saved: session.saved.copyWith(never: true),
      ),
    );
  }
}

/// Whether the rating card is to be shown now: the rules say it is due (or it
/// was put on screen this run and not yet answered), the store this install
/// came from has a page to rate in, and nothing is being recited.
final ratingPromptDueProvider = Provider<bool>((ref) {
  final session = ref.watch(ratingProvider).value;
  if (session == null || session.answered) return false;
  if (!ref.watch(canRateProvider)) return false;
  final config = ref.watch(
    remoteValuesProvider.select((values) => values.ratingPrompt),
  );
  final due =
      session.displayed ||
      RatingPolicy.isDue(
        session.saved,
        config,
        dayKey(ref.read(clockProvider)()),
      );
  // The player is asked last: nothing is recited while the card is not due,
  // and the card steps aside, not away, while something is.
  return due &&
      !ref.watch(recitationControllerProvider.select((s) => s.isActive));
});
