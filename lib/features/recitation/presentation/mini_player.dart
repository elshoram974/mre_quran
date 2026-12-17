import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../mushaf/presentation/reader_bar.dart';
import '../../mushaf/presentation/show_recited.dart';
import '../application/recitation_controller.dart';
import 'full_player_sheet.dart';
import 'player_controls.dart';
import 'player_words.dart';
import 'sleep_timer_sheet.dart';

/// The compact player: what is playing, play or pause, following it in the
/// Mushaf ([showRecitedInMushaf]), next, stop (which closes it), and a thin
/// line of how far the current ayah has played. Tapping its body opens the
/// full player ([showFullPlayer]). Next gives its place to the words where
/// the bar is narrow.
///
/// It draws nothing while no recitation is active (loading, playing, paused
/// or failed). A recording that cannot be played says why in plain words, with
/// a retry. The width is the parent's to set.
class MiniPlayer extends ConsumerWidget {
  /// Creates the mini player.
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(
      recitationControllerProvider.select((state) => state.isActive),
    );
    if (!active) return const SizedBox.shrink();
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: AppTokens.miniPlayerMaxScale,
      child: Semantics(
        container: true,
        child: const ReaderFloatingSurface(
          padding: EdgeInsetsDirectional.zero,
          child: Stack(
            children: [
              _MiniBody(),
              PositionedDirectional(
                top: 0,
                start: 0,
                end: 0,
                child: _MiniProgress(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The row: play or pause, the words (or the retry), the Mushaf, next, stop.
class _MiniBody extends ConsumerWidget {
  const _MiniBody();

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
            PlayerPlayPause(status: status, size: AppTokens.minTarget),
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
                      child: text,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (!failed) ...[
            IconButton(
              tooltip: l10n.playerFollowInMushaf,
              style: _target,
              onPressed: () => unawaited(showRecitedInMushaf(context, ref)),
              icon: const Icon(Icons.menu_book_rounded),
            ),
            if (roomForNext)
              IconButton(
                tooltip: l10n.recBarNext,
                style: _target,
                onPressed: controller.next,
                icon: Icon(playerNextIcon(context)),
              ),
          ],
          Padding(
            padding: const EdgeInsetsDirectional.only(
              end: AppTokens.spaceSmall,
            ),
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

final ButtonStyle _target = IconButton.styleFrom(
  minimumSize: const Size.square(AppTokens.minTarget),
);

/// The thin line along the top edge: how far the current ayah has played.
class _MiniProgress extends ConsumerWidget {
  const _MiniProgress();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(
      recitationControllerProvider.select((state) {
        final total = state.queueDuration?.inMilliseconds ?? 0;
        return total <= 0
            ? 0.0
            : (state.queuePosition.inMilliseconds / total).clamp(0.0, 1.0);
      }),
    );
    return ExcludeSemantics(
      child: LinearProgressIndicator(
        value: value,
        minHeight: AppTokens.barProgressHeight,
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
    );
  }
}
