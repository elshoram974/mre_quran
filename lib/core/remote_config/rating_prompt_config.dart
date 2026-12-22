import 'package:meta/meta.dart';

/// When the app asks to be rated (`rating_prompt` in Remote Config, D-181): a
/// card on a calm screen, after a number of opens, put off for a number of
/// days when the person says «not now», and given up after it has been shown
/// a number of times.
///
/// Every value that is missing or out of range keeps the app's own, so
/// nothing sent from afar can make the card appear at every launch.
@immutable
class RatingPromptConfig {
  /// Creates a configuration; the defaults are the app's own.
  const RatingPromptConfig({
    this.enabled = true,
    this.afterOpens = defaultAfterOpens,
    this.snoozeDays = defaultSnoozeDays,
    this.maxPrompts = defaultMaxPrompts,
  });

  /// Reads `{enabled, after_opens, snooze_days, max_prompts}`; anything that
  /// is not a map gives the defaults, and a field that is not a number in its
  /// range gives its default.
  factory RatingPromptConfig.fromJson(Object? json) {
    if (json is! Map<String, Object?>) return const RatingPromptConfig();
    int number(String key, int fallback, int min, int max) {
      final value = json[key];
      return value is num && value >= min && value <= max
          ? value.toInt()
          : fallback;
    }

    return RatingPromptConfig(
      enabled: json['enabled'] is bool ? json['enabled']! as bool : true,
      afterOpens: number('after_opens', defaultAfterOpens, 1, 1000),
      snoozeDays: number('snooze_days', defaultSnoozeDays, 1, 365),
      maxPrompts: number('max_prompts', defaultMaxPrompts, 1, 20),
    );
  }

  /// Opens before the card is first shown.
  static const int defaultAfterOpens = 10;

  /// Days a «not now» puts the card off.
  static const int defaultSnoozeDays = 14;

  /// Times the card is shown in all, before it stops for good.
  static const int defaultMaxPrompts = 3;

  /// Whether the card is shown at all.
  final bool enabled;

  /// How many times the app has been opened before the card is first shown.
  final int afterOpens;

  /// How many calendar days must pass before it is shown again.
  final int snoozeDays;

  /// How many times it is shown in all.
  final int maxPrompts;

  /// The form `rating_prompt` holds.
  Map<String, Object> toJson() => {
    'enabled': enabled,
    'after_opens': afterOpens,
    'snooze_days': snoozeDays,
    'max_prompts': maxPrompts,
  };

  @override
  bool operator ==(Object other) =>
      other is RatingPromptConfig &&
      other.enabled == enabled &&
      other.afterOpens == afterOpens &&
      other.snoozeDays == snoozeDays &&
      other.maxPrompts == maxPrompts;

  @override
  int get hashCode => Object.hash(enabled, afterOpens, snoozeDays, maxPrompts);
}
