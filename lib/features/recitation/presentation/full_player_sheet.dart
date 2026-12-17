import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../mushaf/presentation/show_recited.dart';
import '../application/recitation_controller.dart';
import '../application/recitation_providers.dart';
import '../domain/reciter.dart';
import 'add_playing_to_playlist.dart';
import 'player_controls.dart';
import 'player_words.dart';
import 'queue_seek_bar.dart';
import 'sleep_timer_sheet.dart';
import 'recitation_bar.dart';

/// Opens the full player over [context]'s screen.
Future<void> showFullPlayer(BuildContext context) => AppSheet.showFilling<void>(
  context: context,
  builder: (_, scroll) => FullPlayerSheet(scroll: scroll),
  initialSize: 0.9,
);

/// The full player: what is playing, the reciter, the playlist, and the
/// controls pinned at the foot, where a thumb reaches them.
///
/// The words, the reciter and the playlist scroll; the progress of the current
/// ayah, previous, play or pause, next, repeat, speed and stop stay at the
/// bottom. It closes by itself when the recitation stops.
class FullPlayerSheet extends ConsumerWidget {
  /// Creates the sheet; [scroll] is the filling sheet's scroll controller,
  /// given to the part that scrolls.
  const FullPlayerSheet({super.key, required this.scroll});

  /// The sheet's scroll controller.
  final ScrollController scroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(recitationControllerProvider.select((state) => state.isActive), (
      _,
      active,
    ) {
      if (!active) Navigator.of(context).maybePop();
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTokens.fullPlayerMaxWidth,
              ),
              child: CustomScrollView(
                controller: scroll,
                slivers: const [
                  SliverToBoxAdapter(child: _Header()),
                  _QueueHeading(),
                  _QueueList(),
                ],
              ),
            ),
          ),
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTokens.fullPlayerMaxWidth,
            ),
            child: const _Controls(),
          ),
        ),
      ],
    );
  }
}

const EdgeInsetsDirectional _gutter = EdgeInsetsDirectional.symmetric(
  horizontal: AppTokens.gutterCompact,
);

/// Surah, ayah and juz, the playlist's name, the reciter, and a failure.
class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final item = ref.watch(
      recitationControllerProvider.select((state) => state.item),
    );
    final playlist = ref.watch(
      recitationControllerProvider.select((state) => state.queue.title),
    );
    final error = ref.watch(
      recitationControllerProvider.select(
        (state) => state.status == RecitationStatus.error ? state.error : null,
      ),
    );
    final Reciter current = ref.watch(currentReciterProvider);
    final Reciter reciter = item?.reciter ?? current;
    final words = PlayerWords.watch(context, ref);
    final basmala = ref.watch(
      recitationControllerProvider.select((state) => state.basmalaPlaying),
    );
    final detail = item == null
        ? ''
        : <String?>[
            words.part(item, basmala: basmala),
            words.juz(item),
          ].nonNulls.join(' · ');
    return Padding(
      padding: _gutter.add(
        const EdgeInsetsDirectional.only(top: AppTokens.spaceSmall),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              item == null ? '' : words.surah(item),
              style: theme.textTheme.headlineSmall,
            ),
          ),
          if (detail.isNotEmpty)
            Text(
              detail,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          if (playlist != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                top: AppTokens.spaceHairline,
              ),
              child: Text(
                l10n.playerPlaylistName(playlist),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: AppTokens.spaceMedium),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Wrap(
                    spacing: AppTokens.spaceSmall,
                    runSpacing: AppTokens.spaceSmall,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      RecitationReciterChip(reciter: reciter),
                      SleepTimerChip(onTap: () => showSleepTimerSheet(context)),
                    ],
                  ),
                ),
              ),
              const AddPlayingButton(),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.square(AppTokens.minTarget),
            ),
            onPressed: () {
              unawaited(showRecitedInMushaf(context, ref));
              Navigator.of(context).pop();
            },
            icon: const Icon(Icons.menu_book_rounded),
            label: Text(l10n.playerFollowInMushaf),
          ),
          if (error != null) ...[
            const SizedBox(height: AppTokens.spaceMedium),
            AppNotice(playerErrorMessage(l10n, error), error: true),
            const SizedBox(height: AppTokens.spaceSmall),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.tonal(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.square(AppTokens.minTarget),
                ),
                onPressed: ref
                    .read(recitationControllerProvider.notifier)
                    .resume,
                child: Text(l10n.recBarRetry),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QueueHeading extends StatelessWidget {
  const _QueueHeading();

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: Padding(
      padding: _gutter.add(
        const EdgeInsetsDirectional.only(
          top: AppTokens.spaceLarge,
          bottom: AppTokens.spaceSmall,
        ),
      ),
      child: Semantics(
        header: true,
        child: Text(
          context.l10n.playerQueue,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    ),
  );
}

/// The recordings from the current one on, built as they scroll into view.
class _QueueList extends ConsumerWidget {
  const _QueueList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(
      recitationControllerProvider.select((state) => state.queue),
    );
    final index = ref.watch(
      recitationControllerProvider.select((state) => state.index),
    );
    final words = PlayerWords.watch(context, ref);
    final controller = ref.read(recitationControllerProvider.notifier);
    final count = (queue.length - index).clamp(0, queue.length);
    return SliverList.builder(
      itemCount: count,
      itemBuilder: (context, i) {
        final at = index + i;
        return _QueueRow(
          key: ValueKey<int>(at),
          title: words.title(queue.items[at]),
          current: i == 0,
          onTap: () => controller.jumpTo(at),
        );
      },
    );
  }
}

class _QueueRow extends StatelessWidget {
  const _QueueRow({
    super.key,
    required this.title,
    required this.current,
    required this.onTap,
  });

  final String title;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: current,
      label: current
          ? '$title, ${l10n.playerQueueCurrent}'
          : l10n.playerQueueJump(title),
      excludeSemantics: true,
      onTap: onTap,
      child: Padding(
        padding: _gutter,
        child: Material(
          type: current ? MaterialType.canvas : MaterialType.transparency,
          color: current ? scheme.secondaryContainer : null,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(AppTokens.radiusSheet / 2),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppTokens.minTarget),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppTokens.spaceMedium,
                  vertical: AppTokens.spaceSmall,
                ),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: AppTokens.iconMedium,
                      child: current
                          ? Icon(
                              Icons.graphic_eq_rounded,
                              color: scheme.onSecondaryContainer,
                            )
                          : null,
                    ),
                    const SizedBox(width: AppTokens.spaceMedium),
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: current ? FontWeight.w700 : null,
                          color: current ? scheme.onSecondaryContainer : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The controls pinned at the foot: progress, transport, repeat, speed, stop.
class _Controls extends ConsumerWidget {
  const _Controls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final status = ref.watch(
      recitationControllerProvider.select((state) => state.status),
    );
    final controller = ref.read(recitationControllerProvider.notifier);
    final style = IconButton.styleFrom(
      minimumSize: const Size.square(AppTokens.playButton),
    );
    return Padding(
      padding: _gutter.add(
        const EdgeInsetsDirectional.only(
          top: AppTokens.spaceSmall,
          bottom: AppTokens.spaceMedium,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const QueueSeekBar(),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: l10n.recBarPrevious,
                style: style,
                onPressed: controller.previous,
                icon: Icon(
                  playerPreviousIcon(context),
                  size: AppTokens.playerStepIcon,
                ),
              ),
              const SizedBox(width: AppTokens.spaceMedium),
              PlayerPlayPause(status: status, size: AppTokens.fullPlayButton),
              const SizedBox(width: AppTokens.spaceMedium),
              IconButton(
                tooltip: l10n.recBarNext,
                style: style,
                onPressed: controller.next,
                icon: Icon(
                  playerNextIcon(context),
                  size: AppTokens.playerStepIcon,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppTokens.spaceSmall,
            children: [
              const RecitationRepeatButton(),
              const RecitationSpeedButton(),
              if (ref.watch(featuresProvider).has(AppFeature.sleepTimer))
                IconButton(
                  tooltip: l10n.playerSleep,
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(AppTokens.minTarget),
                  ),
                  onPressed: () => showSleepTimerSheet(context),
                  icon: const Icon(Icons.bedtime_outlined),
                ),
              IconButton(
                tooltip: l10n.recBarStop,
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(AppTokens.minTarget),
                ),
                onPressed: controller.stop,
                icon: const Icon(Icons.stop_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
