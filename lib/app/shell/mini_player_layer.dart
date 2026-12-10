import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_tokens.dart';
import '../../features/recitation/application/downloads_providers.dart';
import '../../features/recitation/application/recitation_controller.dart';
import '../../features/recitation/application/recitation_storage_providers.dart';
import '../../features/recitation/presentation/mini_player.dart';

/// Lays the [MiniPlayer] at the foot of the tabs' content, above the floating
/// navigation, or at the foot of a page pushed over the shell ([pushed]),
/// while a recitation is active and [enabled].
///
/// The page above keeps clear of it: the bottom padding the shell publishes
/// (the room of the floating bar) moves from the page to the player, so the
/// page's own bottom padding ends where the player begins. The page's place in
/// the tree does not change when the player comes and goes, so no tab loses
/// its state. It slides in and out, at once when animations are off or the
/// keyboard comes.
class MiniPlayerLayer extends ConsumerStatefulWidget {
  /// Creates the layer over [child], the tabs.
  const MiniPlayerLayer({
    super.key,
    required this.enabled,
    required this.child,
    this.pushed = false,
    this.onRoom,
  });

  /// Whether this tab shows the player. False on the Mushaf, which has its
  /// own, and on Listen while its now-playing card is in view.
  final bool enabled;

  /// The tabs, or the pushed page.
  final Widget child;

  /// Whether [child] is a page pushed over the shell, with no shell around it
  /// to paint behind the player or keep it off the screen's sides.
  final bool pushed;

  /// Told how much of the page's foot the player takes, above the bar's own
  /// room, as it is drawn (large text included), and zero without it.
  final ValueChanged<double>? onRoom;

  @override
  ConsumerState<MiniPlayerLayer> createState() => _MiniPlayerLayerState();
}

class _MiniPlayerLayerState extends ConsumerState<MiniPlayerLayer>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Downloads left unfinished go on, after the first frame and only from
    // the shell, which is always there.
    if (!widget.pushed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(downloadsProvider);
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        !widget.pushed &&
        (ref.read(downloadsProvider).value?.activeId != null)) {
      unawaited(ref.read(downloadsProvider.notifier).remeasure());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // The keyboard may be taken off `MediaQuery` by a Scaffold above, which then
  // does not rebuild this, so the view's own change is listened to.
  @override
  void didChangeMetrics() => setState(() {});

  double _room = 0;

  void _report(double room) {
    if (room == _room || widget.onRoom == null) return;
    _room = room;
    // Heard during layout or build, so it is passed on after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onRoom!(_room);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the saved audio under its cap once a recitation starts. The
    // shell is always there to do it, under any pushed page.
    if (!widget.pushed) ref.watch(recitationStorageKeeperProvider);
    final active = ref.watch(
      recitationControllerProvider.select((s) => s.isActive),
    );
    final media = MediaQuery.of(context);
    // Not over the keyboard: it would sit on the typing. The view's own
    // insets are read, as a Scaffold above may have taken them off
    // `MediaQuery`.
    final keyboard = View.of(context).viewInsets.bottom > 0;
    final shown = widget.enabled && active && !keyboard;
    if (!shown) _report(0);
    final layer = TweenAnimationBuilder<double>(
      tween: Tween<double>(end: shown ? 1 : 0),
      duration: keyboard || media.disableAnimations
          ? Duration.zero
          : AppTokens.motionMedium,
      curve: Curves.easeOut,
      builder: (context, t, child) => Column(
        children: [
          Expanded(
            // One structure whether or not the player shows, so the tabs
            // keep their state.
            child: MediaQuery(
              data: media.copyWith(
                padding: media.padding.copyWith(
                  bottom: media.padding.bottom * (1 - t),
                ),
              ),
              child: child!,
            ),
          ),
          if (t > 0)
            ClipRect(
              // The surface's shadow is cut only while it slides.
              clipBehavior: t < 1 ? Clip.hardEdge : Clip.none,
              child: Align(
                alignment: AlignmentDirectional.topCenter,
                heightFactor: t,
                child: _MeasureHeight(
                  onHeight: (height) {
                    if (shown) _report(height - media.padding.bottom);
                  },
                  child: _player(media.padding.bottom),
                ),
              ),
            ),
        ],
      ),
      child: widget.child,
    );
    if (!widget.pushed) return layer;
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: layer,
    );
  }

  Widget _player(double bottom) {
    final player = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppTokens.contentMaxWidth),
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: AppTokens.gutterCompact,
          end: AppTokens.gutterCompact,
          top: AppTokens.spaceSmall,
          bottom: bottom,
        ),
        child: const MiniPlayer(),
      ),
    );
    if (!widget.pushed) return player;
    return SafeArea(top: false, bottom: false, child: player);
  }
}

/// Lifts the snack bars of the [Scaffold]s that [builder] makes clear of the
/// mini player. Those Scaffolds lie around the [MiniPlayerLayer], so they do
/// not know of it: the layer tells its height through the builder's callback
/// ([MiniPlayerLayer.onRoom]).
class SnackBarsAboveMiniPlayer extends StatefulWidget {
  /// Creates the wrapper.
  const SnackBarsAboveMiniPlayer({super.key, required this.builder});

  /// Builds what holds the Scaffolds and the layer.
  final Widget Function(ValueChanged<double> onRoom) builder;

  @override
  State<SnackBarsAboveMiniPlayer> createState() =>
      _SnackBarsAboveMiniPlayerState();
}

class _SnackBarsAboveMiniPlayerState extends State<SnackBarsAboveMiniPlayer> {
  double _room = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        snackBarTheme: theme.snackBarTheme.copyWith(
          // A floating snack bar's own margin, and the player under it.
          insetPadding:
              const EdgeInsets.symmetric(
                horizontal: AppTokens.snackBarGutter,
                vertical: AppTokens.spaceSmall,
              ) +
              EdgeInsets.only(bottom: _room),
        ),
      ),
      child: widget.builder((room) => setState(() => _room = room)),
    );
  }
}

class _MeasureHeight extends SingleChildRenderObjectWidget {
  const _MeasureHeight({required this.onHeight, super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasureHeight(onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMeasureHeight renderObject,
  ) => renderObject
    ..onHeight = onHeight
    ..markNeedsLayout();
}

class _RenderMeasureHeight extends RenderProxyBox {
  _RenderMeasureHeight(this.onHeight);

  ValueChanged<double> onHeight;

  @override
  void performLayout() {
    super.performLayout();
    onHeight(size.height);
  }
}
