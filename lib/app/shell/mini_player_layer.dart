import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_tokens.dart';
import '../../features/recitation/application/recitation_controller.dart';
import '../../features/recitation/application/recitation_storage_providers.dart';
import '../../features/recitation/presentation/mini_player.dart';

/// Lays the [MiniPlayer] at the foot of the tabs' content, above the floating
/// navigation, while a recitation is active and [enabled].
///
/// The page above keeps clear of it: the bottom padding the shell publishes
/// (the room of the floating bar) moves from the page to the player, so the
/// page's own bottom padding ends where the player begins. The page's place in
/// the tree does not change when the player comes and goes, so no tab loses
/// its state.
class MiniPlayerLayer extends ConsumerStatefulWidget {
  /// Creates the layer over [child], the tabs.
  const MiniPlayerLayer({
    super.key,
    required this.enabled,
    required this.child,
  });

  /// Whether this tab shows the player. False on the Mushaf and on Listen,
  /// which have their own, and while the Mushaf is immersive.
  final bool enabled;

  /// The tabs.
  final Widget child;

  @override
  ConsumerState<MiniPlayerLayer> createState() => _MiniPlayerLayerState();
}

class _MiniPlayerLayerState extends ConsumerState<MiniPlayerLayer>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
  Widget build(BuildContext context) {
    // Keeps the saved audio under its cap once a recitation starts.
    ref.watch(recitationStorageKeeperProvider);
    final active = ref.watch(
      recitationControllerProvider.select((s) => s.isActive),
    );
    final media = MediaQuery.of(context);
    // Not over the keyboard: it would sit on the typing. The view's own
    // insets are read, as a Scaffold above may have taken them off
    // `MediaQuery`.
    final keyboard = View.of(context).viewInsets.bottom > 0;
    final shown = widget.enabled && active && !keyboard;
    return Column(
      children: [
        Expanded(
          // One structure whether or not the player shows, so the tabs keep
          // their state.
          child: MediaQuery(
            data: shown
                ? media.copyWith(padding: media.padding.copyWith(bottom: 0))
                : media,
            child: widget.child,
          ),
        ),
        if (shown)
          Padding(
            padding: EdgeInsetsDirectional.only(
              start: AppTokens.gutterCompact,
              end: AppTokens.gutterCompact,
              top: AppTokens.spaceSmall,
              bottom: media.padding.bottom,
            ),
            child: const MiniPlayer(),
          ),
      ],
    );
  }
}
