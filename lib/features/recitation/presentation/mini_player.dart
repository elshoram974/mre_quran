import 'dart:async';

import 'package:flutter/rendering.dart';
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
import 'player_playlist.dart';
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
class MiniPlayer extends ConsumerStatefulWidget {
  /// Creates the mini player.
  const MiniPlayer({super.key, this.compact = false, this.onHeight});

  /// A small pill as wide as its words: play or pause, ringed by how far the
  /// ayah has played, and what is playing.
  final bool compact;

  /// Hears the height of what the player shows, at once at its final value
  /// while its surface is still growing or shrinking to it.
  final ValueChanged<double>? onHeight;

  @override
  ConsumerState<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends ConsumerState<MiniPlayer> {
  // Play or pause is one button in both shapes: it is moved, not made again,
  // and glides from where it was.
  final GlobalKey<_GlideState> _play = GlobalKey<_GlideState>();

  @override
  void didUpdateWidget(MiniPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Read before this build moves it, while it still stands where it was.
    if (oldWidget.compact != widget.compact) _play.currentState?.leave();
  }

  @override
  Widget build(BuildContext context) {
    final compact = widget.compact;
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
          // A press anywhere but on a button opens the full player, and its
          // effect fills the whole surface, to its outline.
          child: InkWell(
            // Said by the words, which name what a tap does.
            excludeFromSemantics: true,
            onTap: () => showFullPlayer(context),
            child: AnimatedSize(
              duration: still ? Duration.zero : AppTokens.motionMedium,
              curve: Curves.easeInOutCubic,
              child: AppMeasureHeight(
                onHeight: widget.onHeight ?? (_) {},
                child: compact
                    ? _MiniBody(compact: true, play: _play)
                    : Stack(
                        children: [
                          _MiniBody(compact: false, play: _play),
                          const PositionedDirectional(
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
      ),
    );
  }
}

/// The row: the Mushaf, the words (or the retry), play or pause, next, stop.
class _MiniBody extends ConsumerWidget {
  const _MiniBody({required this.compact, required this.play});

  final bool compact;

  /// Carries play or pause from one shape to the other.
  final GlobalKey<_GlideState> play;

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
    final timed = ref.watch(
      recitationControllerProvider.select((state) => state.sleep != null),
    );
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final language = Localizations.localeOf(context).languageCode;
    final failed = status == RecitationStatus.error;

    final String first;
    final String second;
    var place = '';
    if (failed) {
      first = playerErrorMessage(l10n, error ?? RecitationErrorKind.other);
      second = '';
    } else {
      final basmala = ref.watch(
        recitationControllerProvider.select((state) => state.basmalaPlaying),
      );
      final istiadha = ref.watch(
        recitationControllerProvider.select((state) => state.istiadhaPlaying),
      );
      first = item == null ? '' : words.surah(item);
      place = item == null
          ? ''
          : words.place(item, basmala: basmala, istiadha: istiadha);
      second = [
        if (place.isNotEmpty) place,
        // First, so that a narrow phone cuts the reciter's name and not it.
        watchPlayingPlaylistName(ref),
        item?.reciter.name(language),
      ].nonNulls.join(' · ');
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
              child: _Glide(
                key: play,
                drawnSize: AppTokens.minTarget - AppTokens.spaceMedium,
                child: PlayerPlayPause(
                  status: status,
                  size: AppTokens.minTarget - AppTokens.spaceMedium,
                ),
              ),
            ),
            Flexible(
              child: Semantics(
                button: true,
                hint: l10n.playerOpen,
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
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              first,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelLarge,
                            ),
                            Text(
                              place,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SleepTimerButton(round: true),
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
          if (!failed) ...[
            const SleepTimerButton(),
            if (timed) const SizedBox(width: AppTokens.spaceSmall),
            _Glide(
              key: play,
              drawnSize: AppTokens.minTarget,
              child: PlayerPlayPause(status: status, size: AppTokens.minTarget),
            ),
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
          // The sleep timer's time takes next's place on a phone.
          row(
            constraints.maxWidth >=
                AppTokens.miniPlayerNextMinWidth +
                    (timed ? AppTokens.miniPlayerTimerWidth : 0),
          ),
    );
  }
}

/// Carries [child] from where it stood to where it now is, growing or
/// shrinking on the way, after [_GlideState.leave].
class _Glide extends StatefulWidget {
  const _Glide({super.key, required this.drawnSize, required this.child});

  /// How wide [child] is drawn, which may be less than the room it takes.
  final double drawnSize;

  final Widget child;

  @override
  State<_Glide> createState() => _GlideState();
}

class _GlideState extends State<_Glide> with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: AppTokens.motionMedium,
    value: 1,
  );

  // Where it was drawn, on the screen.
  Rect? _from;

  /// Notes where [child] stands, before it is moved.
  void leave() {
    if (MediaQuery.disableAnimationsOf(context)) return;
    final box = context.findRenderObject();
    if (box is! _RenderGlide || !box.attached || !box.hasSize) return;
    _from = box.drawn;
    _motion.forward(from: 0);
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _GlideBox(state: this, child: widget.child);
}

class _GlideBox extends SingleChildRenderObjectWidget {
  const _GlideBox({required this.state, required super.child});

  final _GlideState state;

  @override
  _RenderGlide createRenderObject(BuildContext context) => _RenderGlide(state);

  @override
  void updateRenderObject(BuildContext context, _RenderGlide renderObject) =>
      renderObject.markNeedsPaint();
}

/// Paints its child on the way from the old place to its own. The place is
/// read at each frame, as the surface around it is still changing size.
class _RenderGlide extends RenderProxyBox {
  _RenderGlide(this._state);

  final _GlideState _state;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _state._motion.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _state._motion.removeListener(markNeedsPaint);
    super.detach();
  }

  // Where the child is drawn now, on the screen.
  Rect get drawn {
    final here = Rect.fromCircle(
      center: localToGlobal(size.center(Offset.zero)),
      radius: _state.widget.drawnSize / 2,
    );
    final from = _state._from;
    final t = Curves.easeInOutCubic.transform(_state._motion.value);
    return from == null || t >= 1 ? here : Rect.lerp(from, here, t)!;
  }

  Matrix4 get _onTheWay {
    final middle = size.center(Offset.zero);
    final now = drawn;
    final move = now.center - localToGlobal(middle);
    final scale = now.width / _state.widget.drawnSize;
    // About the middle, then on its way.
    return Matrix4.identity()
      ..translateByDouble(middle.dx + move.dx, middle.dy + move.dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-middle.dx, -middle.dy, 0, 1);
  }

  // Where it is painted is where it is, for anything that asks.
  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(_onTheWay);

  @override
  void paint(PaintingContext context, Offset offset) {
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _onTheWay,
      super.paint,
      oldLayer: layer as TransformLayer?,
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
    // Late, so the words are not drawn over play or pause on its way.
    curve: const Interval(0.6, 1, curve: Curves.easeIn),
    // Read out from the start, though not yet seen.
    builder: (context, opacity, child) =>
        Opacity(opacity: opacity, alwaysIncludeSemantics: true, child: child),
    child: child,
  );
}

final ButtonStyle _target = IconButton.styleFrom(
  minimumSize: const Size.square(AppTokens.minTarget),
);

/// How far the surah being heard has played, from 0 to 1.
double _played(WidgetRef ref) => ref.watch(
  recitationControllerProvider.select((state) {
    final total = state.sectionDuration?.inMilliseconds ?? 0;
    return total <= 0
        ? 0.0
        : (state.sectionPosition.inMilliseconds / total).clamp(0.0, 1.0);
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
