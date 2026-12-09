import 'package:meta/meta.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/recitation_prefs.dart';
import 'listen_choices.dart';

/// A repeat choice as the person sees it: a number of times, or without end.
///
/// "Without end" is its own value here, never a big number, so a real count
/// is never shown as an infinity.
@immutable
class ListenRepeat {
  /// [times] times.
  const ListenRepeat.times(this.times) : forever = false;

  /// Without end.
  const ListenRepeat.forever() : times = 0, forever = true;

  /// How many times; 0 for [forever].
  final int times;

  /// Whether it goes on without end.
  final bool forever;

  /// What each ayah may be repeated: once, 2, 3, 5 times, without end.
  static const List<ListenRepeat> eachChoices = <ListenRepeat>[
    ListenRepeat.times(1),
    ListenRepeat.times(2),
    ListenRepeat.times(3),
    ListenRepeat.times(5),
    ListenRepeat.forever(),
  ];

  /// What the whole passage may be repeated: once, 2, 3, 5 times, without end.
  static const List<ListenRepeat> queueChoices = eachChoices;

  /// The choice for the controller's each-ayah count ([RecitationPrefs.maxRepeat]
  /// is its way of saying without end).
  factory ListenRepeat.ofEach(int count) => count >= RecitationPrefs.maxRepeat
      ? const ListenRepeat.forever()
      : ListenRepeat.times(count);

  /// The controller's each-ayah count of this choice.
  int get eachCount => forever ? RecitationPrefs.maxRepeat : times;

  /// What the controller's passage count says for without end.
  static const int queueForever = 0;

  /// The choice for the controller's passage count ([queueForever] is
  /// without end).
  factory ListenRepeat.ofQueue(int count) => count == queueForever
      ? const ListenRepeat.forever()
      : ListenRepeat.times(count);

  /// The controller's passage count of this choice.
  int get queueCount => forever ? queueForever : times;

  /// What it shows and what a screen reader says.
  ///
  /// [digits] writes a number's digits the way the person chose.
  ListenChoice<ListenRepeat> choice(
    AppLocalizations l10n,
    String Function(String) digits,
  ) {
    final spoken = forever
        ? l10n.recBarRepeatForever
        : times <= 1
        ? l10n.listenOnce
        : l10n.recBarRepeatTimes(digits('$times'));
    return (
      value: this,
      label: forever ? l10n.listenRepeatForeverMark : spoken,
      spoken: spoken,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ListenRepeat && other.times == times && other.forever == forever;

  @override
  int get hashCode => Object.hash(times, forever);
}
