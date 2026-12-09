import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';

/// One choice of a [ListenChoices]: its value, what it shows, and what a
/// screen reader says.
typedef ListenChoice<T> = ({T value, String label, String spoken});

/// A row of big choices, one of them chosen.
class ListenChoices<T> extends StatelessWidget {
  /// Creates the choices.
  const ListenChoices({
    super.key,
    required this.choices,
    required this.value,
    required this.onChanged,
  });

  /// The choices, in order.
  final List<ListenChoice<T>> choices;

  /// The chosen one.
  final T value;

  /// Called with the choice the person taps.
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppTokens.spaceSmall,
    runSpacing: AppTokens.spaceSmall,
    children: [
      for (final choice in choices)
        Semantics(
          button: true,
          selected: choice.value == value,
          label: choice.spoken,
          excludeSemantics: true,
          onTap: () => onChanged(choice.value),
          child: ChoiceChip(
            label: Text(choice.label),
            selected: choice.value == value,
            onSelected: (_) => onChanged(choice.value),
          ),
        ),
    ],
  );
}
