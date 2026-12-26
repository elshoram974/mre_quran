import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/downloads/checked_downloads.dart';
import '../../core/downloads/wanted_downloads.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_snack_bar.dart';
import '../../features/recitation/application/downloads_providers.dart';
import '../../features/recitation/application/recitation_controller.dart';
import '../../features/recitation/application/recitation_providers.dart';
import '../../features/recitation/application/recitation_storage_providers.dart';
import '../../features/recitation/data/heard_audio.dart';
import '../../features/recitation/presentation/mini_player.dart';

/// Lays the [MiniPlayer] at the foot of the tabs' content, above the floating
/// navigation, or at the foot of a page pushed over the shell ([pushed]),
/// while a recitation is active and [enabled].
///
/// It floats over the page: the page's bottom padding grows by the player's
/// height, on top of the room of the floating bar, so its last row can be
/// scrolled above the player. The page's place in
/// the tree does not change when the player comes and goes, so no tab loses
/// its state. It slides in and out, at once when animations are off or the
/// keyboard comes.
///
/// It folds to a small pill while the page is read down, and is full again
/// when it is scrolled up (D-249), each only after the page has moved a little
/// that way, so a finger settling on the page does not set it off. The page's room stays that of the full
/// player, so nothing under it is laid out again.
class MiniPlayerLayer extends ConsumerStatefulWidget {
  /// Creates the layer over [child], the tabs.
  const MiniPlayerLayer({
    super.key,
    required this.enabled,
    required this.child,
    this.pushed = false,
    this.onRoom,
    this.page,
  });

  /// Whether this tab shows the player. False on the Mushaf, which has its
  /// own, and on Listen while its now-playing card is in view.
  final bool enabled;

  /// The tabs, or the pushed page.
  final Widget child;

  /// Whether [child] is a page pushed over the shell, with no shell around it
  /// to paint behind the player or keep it off the screen's sides.
  final bool pushed;

  /// Which page [child] shows, such as the tab. The player is full again when
  /// it changes.
  final Object? page;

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
        if (!mounted) return;
        ref.read(downloadsProvider);
        // So are the adhan voices and tafsirs the system let go.
        unawaited(
          carryOnWanted(
            ref.read(wantedDownloadsProvider),
            ref.read(checkedDownloadsProvider),
          ),
        );
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        !widget.pushed &&
        (ref.read(downloadsProvider).value?.entries.isNotEmpty ?? false)) {
      unawaited(ref.read(downloadsProvider.notifier).comeBack());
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

  @override
  void didUpdateWidget(MiniPlayerLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page) {
      _compact = false;
      _travel = 0;
    }
  }

  bool _compact = false;

  // Said once: the phone is too full for what is heard to be kept.
  bool _toldLowSpace = false;

  Future<void> _tellLowSpace() async {
    if (_toldLowSpace) return;
    final free = await ref.read(heardAudioProvider).freeBytes();
    if (!mounted || free == null || free >= PlayerHeardAudio.minFreeBytes) {
      return;
    }
    _toldLowSpace = true;
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(AppSnackBar(context.l10n.recLowSpace));
  }

  // Whether the player is on the page, so its scrolling is its business.
  bool _shown = false;

  // The way the person is scrolling, and how far the page has gone that way.
  ScrollDirection _way = ScrollDirection.idle;
  double _travel = 0;

  bool _onScroll(ScrollNotification scroll) {
    final metrics = scroll.metrics;
    if (!_shown || metrics.axis != Axis.vertical) return false;
    var compact = _compact;
    if (scroll is UserScrollNotification) {
      // Turning back starts the count again.
      if (scroll.direction != ScrollDirection.idle &&
          scroll.direction != _way) {
        _way = scroll.direction;
        _travel = 0;
      }
    } else if (scroll is ScrollUpdateNotification ||
        scroll is ScrollEndNotification) {
      if (metrics.pixels <= metrics.minScrollExtent) {
        compact = false;
        _travel = 0;
      } else if (scroll is ScrollUpdateNotification && !metrics.outOfRange) {
        // Not the bounce at an end, which goes the other way by itself.
        final delta = scroll.scrollDelta ?? 0;
        if (_way == ScrollDirection.reverse && delta > 0) {
          _travel += delta;
          // A screen reader keeps every control.
          if (_travel >= AppTokens.playerFoldDrag &&
              !MediaQuery.accessibleNavigationOf(context)) {
            compact = true;
          }
        } else if (_way == ScrollDirection.forward && delta < 0) {
          _travel -= delta;
          if (_travel >= AppTokens.playerUnfoldDrag) compact = false;
        }
      }
    }
    if (compact != _compact) setState(() => _compact = compact);
    return false;
  }

  double _room = 0;

  // The player's height as drawn, its gaps included; a first guess until it
  // has been laid out once.
  double _height = AppTokens.miniPlayerHeight + AppTokens.spaceSmall * 2;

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
    if (!widget.pushed) {
      ref.watch(recitationStorageKeeperProvider);
      ref.listen(recitationControllerProvider.select((s) => s.isActive), (
        _,
        active,
      ) {
        if (active) unawaited(_tellLowSpace());
      });
    }
    final active = ref.watch(
      recitationControllerProvider.select((s) => s.isActive),
    );
    final media = MediaQuery.of(context);
    // Not over the keyboard: it would sit on the typing. The view's own
    // insets are read, as a Scaffold above may have taken them off
    // `MediaQuery`.
    final keyboard = View.of(context).viewInsets.bottom > 0;
    final shown = widget.enabled && active && !keyboard;
    _shown = shown;
    if (!shown) {
      _compact = false;
      _way = ScrollDirection.idle;
      _travel = 0;
      _report(0);
    }
    // Why a recording failed is read whole, with its retry.
    final failed = ref.watch(
      recitationControllerProvider.select(
        (s) => s.status == RecitationStatus.error,
      ),
    );
    final compact = _compact && !failed;
    final layer = TweenAnimationBuilder<double>(
      tween: Tween<double>(end: shown ? 1 : 0),
      duration: keyboard || media.disableAnimations
          ? Duration.zero
          : AppTokens.motionMedium,
      curve: Curves.easeOut,
      // The player floats over the page, with nothing painted behind it: the
      // page scrolls under it as it does under the navigation, and keeps its
      // last row clear through the bottom padding. One structure whether or
      // not the player shows, so the tabs keep their state.
      builder: (context, t, child) => Stack(
        children: [
          Positioned.fill(
            child: MediaQuery(
              // A pushed page's own Scaffold places its snack bars by the
              // view padding, so that grows too.
              data: media.copyWith(
                padding: media.padding.copyWith(
                  bottom: media.padding.bottom + _height * t,
                ),
                viewPadding: widget.pushed
                    ? media.viewPadding.copyWith(
                        bottom: media.viewPadding.bottom + _height * t,
                      )
                    : null,
              ),
              child: child!,
            ),
          ),
          if (t > 0)
            PositionedDirectional(
              start: 0,
              end: 0,
              bottom: 0,
              child: FractionalTranslation(
                translation: Offset(0, 1 - t),
                child: _player(
                  media.padding.bottom,
                  compact: compact,
                  shown: shown,
                ),
              ),
            ),
        ],
      ),
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: widget.child,
      ),
    );
    if (!widget.pushed) return layer;
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: layer,
    );
  }

  // Heard during layout, so the page's room follows after the frame.
  void _measured(double height, {required bool shown}) {
    if (shown) _report(height);
    if (height == _height) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && height != _height) setState(() => _height = height);
    });
  }

  Widget _player(double bottom, {required bool compact, required bool shown}) {
    final player = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppTokens.playerBarMaxWidth),
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: AppTokens.gutterCompact,
          end: AppTokens.gutterCompact,
          top: AppTokens.spaceSmall,
          bottom: bottom + AppTokens.spaceSmall,
        ),
        child: Align(
          alignment: AlignmentDirectional.bottomCenter,
          heightFactor: 1,
          child: MiniPlayer(
            compact: compact,
            // Only the full player is the page's room.
            onHeight: (height) {
              if (!compact) {
                _measured(height + AppTokens.spaceSmall * 2, shown: shown);
              }
            },
          ),
        ),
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
