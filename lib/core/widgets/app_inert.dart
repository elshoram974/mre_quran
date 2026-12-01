import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

/// A page, or a part of one, drawn before what it needs has loaded
/// (`docs/UI_RULES.md`, section 5, rule 9).
///
/// While [inert], [child] stays in its place but is dimmed to
/// [AppTokens.inertOpacity], deaf to touches and to the keyboard, and silent
/// to screen readers, so nothing it shows before its data comes is taken for
/// true. When [inert] turns false it comes alive where it stands, fading up
/// (at once with animations off); nothing in it moves.
class AppInert extends StatelessWidget {
  /// Creates the wrapper around [child].
  const AppInert({super.key, required this.inert, required this.child});

  /// Whether [child] is still waiting for its data.
  final bool inert;

  /// What is drawn.
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: inert,
    child: ExcludeFocus(
      excluding: inert,
      child: ExcludeSemantics(
        excluding: inert,
        child: AnimatedOpacity(
          opacity: inert ? AppTokens.inertOpacity : 1,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : AppTokens.motionMedium,
          child: child,
        ),
      ),
    ),
  );
}
