import 'package:meta/meta.dart';

import '../../../core/remote_config/rating_prompt_config.dart';
import '../../../core/time/day_key.dart';

/// What the app remembers, on the device only, about asking to be rated.
@immutable
class RatingState {
  /// Creates the state; the default is an app never opened.
  const RatingState({
    this.opens = 0,
    this.shown = 0,
    this.lastShown,
    this.never = false,
    this.rated = false,
  });

  /// Reads the saved form; anything unreadable gives the default.
  factory RatingState.fromJson(Object? json) {
    if (json is! Map<String, Object?>) return const RatingState();
    int count(String key) {
      final value = json[key];
      return value is int && value >= 0 ? value : 0;
    }

    final last = json['last_shown'];
    return RatingState(
      opens: count('opens'),
      shown: count('shown'),
      lastShown: last is String && isDayKey(last) ? last : null,
      never: json['never'] == true,
      rated: json['rated'] == true,
    );
  }

  /// How many times the app has been started.
  final int opens;

  /// How many times the card was shown.
  final int shown;

  /// The calendar day the card was last shown, `YYYY-MM-DD`, or null.
  final String? lastShown;

  /// Whether the person asked never to be asked again.
  final bool never;

  /// Whether the person went to rate the app.
  final bool rated;

  /// The saved form.
  Map<String, Object?> toJson() => {
    'opens': opens,
    'shown': shown,
    'last_shown': lastShown,
    'never': never,
    'rated': rated,
  };

  /// A copy with the given fields changed.
  RatingState copyWith({
    int? opens,
    int? shown,
    String? lastShown,
    bool? never,
    bool? rated,
  }) => RatingState(
    opens: opens ?? this.opens,
    shown: shown ?? this.shown,
    lastShown: lastShown ?? this.lastShown,
    never: never ?? this.never,
    rated: rated ?? this.rated,
  );

  /// This state when the clock has gone back past [lastShown] (the person
  /// changed it): the last showing is taken to be [today], so the wait starts
  /// again from the clock as it now reads and cannot last until the old date.
  RatingState steadiedAt(String today) =>
      lastShown != null && lastShown!.compareTo(today) > 0
      ? copyWith(lastShown: today)
      : this;

  @override
  bool operator ==(Object other) =>
      other is RatingState &&
      other.opens == opens &&
      other.shown == shown &&
      other.lastShown == lastShown &&
      other.never == never &&
      other.rated == rated;

  @override
  int get hashCode => Object.hash(opens, shown, lastShown, never, rated);
}

/// When the app asks to be rated.
abstract final class RatingPolicy {
  /// Whether the card is due on [today]: it is on, the person has not rated
  /// nor asked never to be asked, the app has been opened enough, it has not
  /// been shown as often as allowed, and the days since it was last shown
  /// have passed. A day that reads before the last showing is not enough.
  static bool isDue(
    RatingState state,
    RatingPromptConfig config,
    String today,
  ) {
    if (!config.enabled || state.never || state.rated) return false;
    if (state.opens < config.afterOpens) return false;
    if (state.shown >= config.maxPrompts) return false;
    final last = state.lastShown;
    if (last == null) return true;
    return daysBetween(last, today) >= config.snoozeDays;
  }
}
