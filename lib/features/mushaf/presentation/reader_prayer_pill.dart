import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/ticking_clock.dart';
import '../../prayer/application/prayer_provider.dart';
import '../../prayer/domain/awaited_moment.dart';
import '../../prayer/presentation/moment_passed.dart';
import '../../prayer/presentation/prayer_labels.dart';
import '../../prayer/presentation/second_clock.dart';
import '../../settings/application/digits_provider.dart';
import 'reader_bar.dart';

/// A small pill floating under the reader's toolbar while its bars show: what
/// is awaited (an iqama, sunrise or the next prayer) and the time left to it,
/// to the second («العصر بعد ١:٢٤:٠٥»). A tap opens the prayer times.
///
/// It keeps its own [SecondClock], which stops while [TickerMode] is off (the
/// reader turns it off while the bars are hidden, and the shell while the tab
/// is out of sight) and while the app is in the background. On a tick only
/// the line of text is built again, inside its own [RepaintBoundary]; the
/// reader under it is never touched.
class ReaderPrayerPill extends StatelessWidget {
  /// Creates the pill counting down to [awaited].
  const ReaderPrayerPill({super.key, required this.awaited, this.onTap});

  /// The moment counted down to.
  final AwaitedMoment awaited;

  /// Opens the prayer times; null where they are not offered.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final line = Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppTokens.spaceMedium,
        vertical: AppTokens.spaceTiny,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            switch (awaited.kind) {
              AwaitedKind.iqama => Icons.record_voice_over_outlined,
              AwaitedKind.sunrise => sunriseIcon,
              AwaitedKind.prayer => prayerIcon(awaited.prayer),
            },
            size: AppTokens.iconSmall,
            color: scheme.primary,
          ),
          const SizedBox(width: AppTokens.spaceSmall),
          Flexible(
            child: SecondClock(
              child: RepaintBoundary(
                child: ReaderPrayerCountdown(awaited: awaited),
              ),
            ),
          ),
        ],
      ),
    );
    // As large as the toolbar's words may grow, so it never covers more of
    // the page than the bars do.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: MergeSemantics(
        child: Semantics(
          button: onTap != null,
          hint: onTap == null ? null : context.l10n.prayerTimesTitle,
          // The pill stays small; what takes a finger is 48dp high.
          child: GestureDetector(
            // Where nothing opens, the page under the margin keeps its taps.
            behavior: onTap == null
                ? HitTestBehavior.deferToChild
                : HitTestBehavior.opaque,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppTokens.minTarget),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: ReaderFloatingSurface(
                  padding: EdgeInsetsDirectional.zero,
                  child: InkWell(
                    onTap: onTap,
                    excludeFromSemantics: true,
                    child: line,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The pill's line: what is awaited and the time left to it as
/// hours:minutes:seconds. The only widget that the clock above it builds
/// again each second.
class ReaderPrayerCountdown extends ConsumerWidget {
  /// Creates the line counting down to [awaited].
  const ReaderPrayerCountdown({super.key, required this.awaited});

  /// The moment counted down to.
  final AwaitedMoment awaited;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    SecondClock.watch(context);
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(displayDigitsFormatterProvider);
    refreshWhenPassed(context, ref, awaited.at);
    final left = digits(
      formatCountdownClock(awaited.at.difference(ref.read(clockProvider)())),
    );
    final name = prayerNameOn(l10n, awaited.prayer, awaited.day);
    return Text(
      switch (awaited.kind) {
        AwaitedKind.iqama => l10n.iqamaCardSubtitle(name, left),
        AwaitedKind.sunrise => l10n.readerNextPrayerIn(
          l10n.prayerSunrise,
          left,
        ),
        AwaitedKind.prayer => l10n.readerNextPrayerIn(name, left),
      },
      textAlign: TextAlign.center,
      style: theme.textTheme.labelLarge?.copyWith(
        color: theme.colorScheme.onSurface,
        // Digits keep their width, so the pill does not shake each second.
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// [left] as `h:mm:ss`, never below zero: `1:24:05`, `0:00:09`.
String formatCountdownClock(Duration left) {
  final seconds = left.isNegative ? 0 : left.inSeconds;
  String two(int value) => value.toString().padLeft(2, '0');
  return '${seconds ~/ 3600}:${two(seconds % 3600 ~/ 60)}:${two(seconds % 60)}';
}
