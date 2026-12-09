import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_sheet.dart';
import '../application/recitation_controller.dart';
import '../application/recitation_providers.dart';
import '../domain/reciter.dart';
import 'player_controls.dart';
import 'player_words.dart';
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
    final detail = item == null
        ? ''
        : <String?>[words.part(item), words.juz(item)].nonNulls.join(' · ');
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
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: RecitationReciterChip(reciter: reciter),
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
          const _SeekBar(),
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

/// The progress of the whole queue, to drag, with its times.
///
/// One position is shown by the thumb and by the elapsed time: the one under
/// the finger while dragging (with a floating label naming the ayah it is on),
/// then the target until the player has moved there, else the player's own.
/// The bar fills in the reading direction, the elapsed time sits at its start
/// and the whole length at its end (with «≈» before it while some lengths are
/// estimates). A step by keyboard or by a screen reader moves the player at
/// once.
class _SeekBar extends ConsumerStatefulWidget {
  const _SeekBar();

  @override
  ConsumerState<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends ConsumerState<_SeekBar> {
  /// Milliseconds the person asked for, until the player is there; else null.
  double? _pending;

  /// Whether a finger is on the thumb.
  bool _dragging = false;

  Future<void> _commit(double milliseconds) async {
    setState(() => _pending = milliseconds);
    try {
      await ref
          .read(recitationControllerProvider.notifier)
          .seekInQueue(Duration(milliseconds: milliseconds.round()));
    } finally {
      if (mounted && _pending == milliseconds) {
        setState(() => _pending = null);
      }
    }
  }

  /// The time at [target] and, when known, the ayah it falls on.
  String _dragLabel(PlayerWords words, Duration target) {
    final place = _placeAt(words, target);
    final time = words.time(target);
    return place.isEmpty ? time : '$time · $place';
  }

  /// The ayah the thumb is on at [target]: with its surah when the queue
  /// crosses surahs.
  String _placeAt(PlayerWords words, Duration target) {
    final state = ref.read(recitationControllerProvider);
    final queue = state.queue;
    if (queue.isEmpty || state.timeline.isEmpty) return '';
    final item = queue.items[state.timeline.itemAt(target)];
    final crosses = queue.items.first.surah != queue.items.last.surah;
    return crosses ? words.title(item) : words.part(item);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final (position, duration, estimated) = ref.watch(
      recitationControllerProvider.select(
        (s) => (s.queuePosition, s.queueDuration, s.queueEstimated),
      ),
    );
    final words = PlayerWords.watch(context, ref);
    final total = (duration?.inMilliseconds ?? 0).toDouble();
    final seekable = total > 0;
    final shown = seekable
        ? (_pending ?? position.inMilliseconds.toDouble()).clamp(0.0, total)
        : 0.0;
    final shownTime = Duration(milliseconds: shown.round());
    final labelStyle = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final totalText = duration == null
        ? words.time(null)
        : estimated
        ? l10n.playerTotalEstimated(words.time(duration))
        : words.time(duration);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          container: true,
          label: l10n.playerSeek,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppTokens.minTarget),
            child: SliderTheme(
              data: SliderTheme.of(context)
                  .copyWith(showValueIndicator: ShowValueIndicator.onDrag),
              child: Slider(
                value: shown,
                max: seekable ? total : 1,
                label: _dragging && seekable
                    ? _dragLabel(words, shownTime)
                    : null,
                semanticFormatterCallback: (_) => l10n.playerSeekValue(
                  words.time(shownTime),
                  words.time(duration),
                ),
                onChangeStart: seekable
                    ? (_) => setState(() => _dragging = true)
                    : null,
                onChanged: seekable
                    ? (value) {
                        if (_dragging) {
                          setState(() => _pending = value);
                        } else {
                          // A step by keyboard or by a screen reader.
                          _commit(value);
                        }
                      }
                    : null,
                onChangeEnd: seekable
                    ? (value) {
                        setState(() => _dragging = false);
                        _commit(value);
                      }
                    : null,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppTokens.spaceMedium,
          ),
          child: ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  words.time(seekable ? shownTime : null),
                  style: labelStyle,
                ),
                Text(totalText, style: labelStyle),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
