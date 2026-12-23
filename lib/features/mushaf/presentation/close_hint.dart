import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import 'flip/book_flip.dart';

/// The line telling that the book closes past [end], and which way to pull.
/// It comes and goes over [life], takes no touches, and is opaque since it may
/// lie over the page.
class CloseHint extends StatelessWidget {
  /// Shows the hint for [end] as [life] runs from 0 to 1.
  const CloseHint({super.key, required this.end, required this.life});

  /// The end the reader is at.
  final BookEnd end;

  /// How much of the hint's time has passed.
  final Animation<double> life;

  /// The shares of its life spent fading in and out.
  static const double _in = 0.07;
  static const double _out = 0.1;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final front = end == BookEnd.front;
    final text = front
        ? context.l10n.mushafCloseHintFront
        : context.l10n.mushafCloseHintBack;
    final pill = Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppTokens.spaceMedium,
        vertical: AppTokens.spaceSmall,
      ),
      decoration: ShapeDecoration(
        color: scheme.inverseSurface,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The way the hand goes, the same in every language.
          Icon(
            front ? Icons.swipe_left_rounded : Icons.swipe_right_rounded,
            color: scheme.onInverseSurface,
          ),
          const SizedBox(width: AppTokens.spaceSmall),
          Flexible(
            child: Text(
              text,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: scheme.onInverseSurface),
            ),
          ),
        ],
      ),
    );
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: life,
        builder: (context, child) {
          final t = life.value;
          if (t <= 0 || t >= 1) return const SizedBox.shrink();
          final opacity = t < _in
              ? t / _in
              : (t > 1 - _out ? (1 - t) / _out : 1.0);
          return Opacity(opacity: opacity, child: child);
        },
        child: Semantics(liveRegion: true, child: pill),
      ),
    );
  }
}
