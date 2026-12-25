import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_measure_height.dart';
import '../../../core/widgets/app_progress_ring.dart';
import '../../mushaf/presentation/reader_bar.dart';
import '../../mushaf/presentation/show_recited.dart';
import '../application/recitation_controller.dart';
import '../application/recitation_providers.dart';
import 'full_player_sheet.dart';
import 'player_controls.dart';
import 'player_words.dart';
import 'sleep_timer_sheet.dart';

/// The mini player: what is playing, play or pause, following it in the
/// Mushaf ([showRecitedInMushaf]), next, stop (which closes it), and a thin
/// line of how far the current ayah has played. Tapping its body opens the
/// full player ([showFullPlayer]). Next gives its place to the words where
/// the bar is narrow.
///
/// It draws nothing while no recitation is active (loading, playing, paused
/// or failed). A recording that cannot be played says why in plain words, with
/// a retry. The width is the parent's to set, except when [compact].
class MiniPlayer extends ConsumerWidget {
  /// Creates the mini player.
  const MiniPlayer({super.key, this.compact = false, this.onHeight});

  /// A small pill as wide as its words: play or pause, ringed by how far the
  /// ayah has played, and what is playing.
  final bool compact;

  /// Hears the height of what the player shows, at once at its final value
  /// while its surface is still growing or shrinking to it.
  final ValueChanged<double>? onHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(
      recitationControllerProvider.select((state) => state.isActive),
    );
    if (!active) return const SizedBox.shrink();
    final still = MediaQuery.disableAnimationsOf(context);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: AppTokens.miniPlayerMaxScale,
      child: Semantics(
        container: true,
        child: ReaderFloatingSurface(
          padding: EdgeInsetsDirectional.zero,
          // A card while full, a pill while small.
          shape: compact
              ? const StadiumBorder()
              : RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusCard),
                ),
          soft: true,
          // The surface itself grows and shrinks between the two, and what
          // it then holds fades in.
          child: AnimatedSize(
            duration: still ? Duration.zero : AppTokens.motionMedium,
            curve: Curves.easeInOutCubic,
            child: AppMeasureHeight(
              onHeight: onHeight ?? (_) {},
              child: compact
                  ? const _MiniBody(compact: true)
                  : const Stack(
                      children: [
                        _MiniBody(compact: false),
                        PositionedDirectional(
                          bottom: 0,
                          start: AppTokens.spaceMedium,
                          end: AppTokens.spaceMedium,
                          child: _MiniProgress(),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The row: the Mushaf, the words (or the retry), play or pause, next, stop.
class _MiniBody extends ConsumerWidget {
  const _MiniBody({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final status = ref.watch(
      recitationControllerProvider.select((state) => state.status),
    );
    final error = ref.watch(
      recitationControllerProvider.select((state) => state.error),
    );
    final item = ref.watch(
      recitationControllerProvider.select((state) => state.item),
    );
    final controller = ref.read(recitationControllerProvider.notifier);
    final words = PlayerWords.watch(context, ref);
    final bySurah = ref.watch(
      recitationPrefsProvider.select((p) => p.value?.stepBySurah ?? false),
    );
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final language = Localizations.localeOf(context).languageCode;
    final failed = status == RecitationStatus.error;

    final String first;
    final String second;
    if (failed) {
      first = playerErrorMessage(l10n, error ?? RecitationErrorKind.other);
      second = '';
    } else {
      final basmala = ref.watch(
        recitationControllerProvider.select((state) => state.basmalaPlaying),
      );
      first = item == null ? '' : words.title(item, basmala: basmala);
      second = item?.reciter.name(language) ?? '';
    }

    if (compact && !failed) {
      return Padding(
        padding: const EdgeInsetsDirectional.all(AppTokens.spaceTiny),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppProgressRing(
              value: _played(ref),
              size: AppTokens.minTarget,
              child: PlayerPlayPause(
                status: status,
                size: AppTokens.minTarget - AppTokens.spaceMedium,
              ),
            ),
            Flexible(
              child: Semantics(
                button: true,
                hint: l10n.playerOpen,
                onTap: () => showFullPlayer(context),
                child: InkWell(
                  onTap: () => showFullPlayer(context),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppTokens.minTarget,
                    ),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: AppTokens.spaceSmall,
                        end: AppTokens.spaceMedium,
                      ),
                      child: Align(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: _FadeIn(
                          child: Text(
                            first,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          first,
          // Why it failed is read whole; what plays is one line.
          maxLines: failed ? null : 1,
          overflow: failed ? null : TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            color: failed ? scheme.error : null,
          ),
        ),
        if (failed)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              top: AppTokens.spaceSmall,
            ),
            child: FilledButton.tonal(
              style: FilledButton.styleFrom(
                minimumSize: const Size.square(AppTokens.minTarget),
              ),
              onPressed: controller.resume,
              child: Text(l10n.recBarRetry),
            ),
          )
        else if (second.isNotEmpty)
          Text(
            second,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        if (!failed)
          const Padding(
            padding: EdgeInsetsDirectional.only(top: AppTokens.spaceHairline),
            child: SleepTimerChip(),
          ),
      ],
    );

    // The Mushaf at the start, as the recording's own mark; what plays; then
    // the transport, play the one filled button.
    Widget row(bool roomForNext) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppTokens.miniPlayerHeight),
      child: Row(
        children: [
          const SizedBox(width: AppTokens.spaceSmall),
          if (failed)
            const SizedBox.square(
              dimension: AppTokens.minTarget,
              child: Icon(Icons.error_outline_rounded),
            )
          else
            IconButton.filledTonal(
              tooltip: l10n.playerFollowInMushaf,
              style: IconButton.styleFrom(
                minimumSize: const Size.square(AppTokens.minTarget),
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusField),
                ),
              ),
              onPressed: () => unawaited(showRecitedInMushaf(context, ref)),
              icon: const Icon(Icons.menu_book_rounded),
            ),
          Expanded(
            child: Semantics(
              button: true,
              hint: l10n.playerOpen,
              onTap: () => showFullPlayer(context),
              child: InkWell(
                onTap: () => showFullPlayer(context),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppTokens.miniPlayerHeight,
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppTokens.spaceSmall,
                      vertical: AppTokens.spaceSmall,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: _FadeIn(child: text),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (!failed) ...[
            PlayerPlayPause(status: status, size: AppTokens.minTarget),
            if (roomForNext)
              IconButton(
                tooltip: bySurah ? l10n.playerNextSurah : l10n.recBarNext,
                style: _target,
                onPressed: bySurah ? controller.nextSection : controller.next,
                icon: Icon(playerNextIcon(context)),
              ),
          ],
          Padding(
            padding: const EdgeInsetsDirectional.only(end: AppTokens.spaceTiny),
            child: IconButton(
              tooltip: l10n.recBarStop,
              style: _target,
              onPressed: controller.stop,
              icon: const Icon(Icons.close_rounded),
            ),
          ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) =>
          row(constraints.maxWidth >= AppTokens.miniPlayerNextMinWidth),
    );
  }
}

/// Fades [child] in when it is first shown, so what a change of size brings
/// does not pop, while the play button stays as it is.
class _FadeIn extends StatelessWidget {
  const _FadeIn({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween<double>(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppTokens.motionMedium,
    curve: Curves.easeIn,
    builder: (context, opacity, child) =>
        Opacity(opacity: opacity, child: child),
    child: child,
  );
}

final ButtonStyle _target = IconButton.styleFrom(
  minimumSize: const Size.square(AppTokens.minTarget),
);

/// How far the current ayah has played, from 0 to 1.
double _played(WidgetRef ref) => ref.watch(
  recitationControllerProvider.select((state) {
    final total = state.queueDuration?.inMilliseconds ?? 0;
    return total <= 0
        ? 0.0
        : (state.queuePosition.inMilliseconds / total).clamp(0.0, 1.0);
  }),
);

/// The thin line along the foot: how far the current ayah has played.
class _MiniProgress extends ConsumerWidget {
  const _MiniProgress();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = _played(ref);
    return ExcludeSemantics(
      child: LinearProgressIndicator(
        value: value,
        borderRadius: BorderRadius.circular(AppTokens.barProgressHeight),
        minHeight: AppTokens.barProgressHeight,
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
    );
  }
}
