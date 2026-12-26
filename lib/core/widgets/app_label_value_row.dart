import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// A fact and its value: [label] at the reading start, [value] against the far
/// end, so the values of several rows stand in one line.
///
/// Each takes half of the row and wraps in it, so large text never pushes the
/// value out.
class AppLabelValueRow extends StatelessWidget {
  /// Creates the row of [label] and [value].
  const AppLabelValueRow({
    super.key,
    required this.label,
    required this.value,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  /// What the value is.
  final Widget label;

  /// The value, as wide as its words.
  final Widget value;

  /// How the two sit beside each other when one wraps.
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: crossAxisAlignment,
    children: [
      Expanded(child: label),
      const SizedBox(width: AppTokens.spaceMedium),
      // Expanded, not Flexible: a short value would stop in the middle.
      Expanded(
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          heightFactor: 1,
          child: value,
        ),
      ),
    ],
  );
}
