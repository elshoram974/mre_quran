import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../application/ayah_selection_provider.dart';
import '../application/reader_book_end_provider.dart';
import '../application/reader_immersive_provider.dart';
import '../domain/book_end.dart';
import 'reader_bar.dart';

/// The closing hint's place over the reader's bottom controls: there when the
/// reader comes to an end of the Mushaf, gone while ayahs are being chosen or
/// the scrubber is open. Each return to it starts the hint again.
class ReaderCloseHintLayer extends ConsumerWidget {
  /// Creates the layer.
  const ReaderCloseHintLayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final end = ref.watch(readerBookEndProvider);
    final choosing = ref.watch(ayahSelectionProvider.select((s) => s != null));
    final scrubbing = ref.watch(readerScrubberProvider);
    if (end == null || choosing || scrubbing) return const SizedBox.shrink();
    return CloseHint(key: ValueKey(end), end: end);
  }
}

/// The pill telling that the book closes past [end], and which way to pull.
/// It rises in, stays [AppTokens.closeHintLife] to be read, and fades. It
/// takes no touches. It plays again whenever its tab comes back to the screen.
class CloseHint extends StatefulWidget {
  /// Shows the hint for [end].
  const CloseHint({super.key, required this.end});

  /// The end the reader is at.
  final BookEnd end;

  @override
  State<CloseHint> createState() => _CloseHintState();
}

class _CloseHintState extends State<CloseHint>
    with SingleTickerProviderStateMixin {
  static final Duration _total =
      AppTokens.motionMedium * 2 + AppTokens.closeHintLife;

  /// The share of the whole spent arriving, and as much leaving.
  static final double _edge =
      AppTokens.motionMedium.inMicroseconds / _total.inMicroseconds;

  late final AnimationController _life = AnimationController(
    vsync: this,
    duration: _total,
    // Time to read is time to read, with animations off too.
    animationBehavior: AnimationBehavior.preserve,
  );

  bool _onScreen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final onScreen = TickerMode.valuesOf(context).enabled;
    if (onScreen && !_onScreen) _life.forward(from: 0);
    if (!onScreen) _life.value = 0;
    _onScreen = onScreen;
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final front = widget.end == BookEnd.front;
    final still = MediaQuery.disableAnimationsOf(context);
    // The way the hand goes, the same in every language.
    final way = front ? -1.0 : 1.0;
    final pill = MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: ReaderFloatingSurface(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        ),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppTokens.spaceMedium,
          vertical: AppTokens.spaceSmall,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Nudges the way to pull while the words are read.
            AnimatedBuilder(
              animation: _life,
              builder: (context, child) => Transform.translate(
                offset: Offset(
                  still
                      ? 0
                      : way *
                            AppTokens.closeHintNudge *
                            math.pow(math.sin(_life.value * math.pi * 4), 2),
                  0,
                ),
                child: child,
              ),
              child: Icon(
                front ? Icons.swipe_left_rounded : Icons.swipe_right_rounded,
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: AppTokens.spaceMedium),
            Flexible(
              child: Text(
                front
                    ? context.l10n.mushafCloseHintFront
                    : context.l10n.mushafCloseHintBack,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _life,
        builder: (context, child) {
          final t = _life.value;
          if (t <= 0 || t >= 1) return const SizedBox.shrink();
          final shown = Curves.easeOutCubic.transform(
            math.min(1, math.min(t, 1 - t) / _edge),
          );
          return Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: AppTokens.spaceSmall,
            ),
            child: Opacity(
              opacity: shown,
              child: Transform.translate(
                offset: Offset(
                  0,
                  still ? 0 : (1 - shown) * AppTokens.spaceLarge,
                ),
                child: child,
              ),
            ),
          );
        },
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTokens.playerBarMaxWidth,
            ),
            child: Semantics(liveRegion: true, child: pill),
          ),
        ),
      ),
    );
  }
}
