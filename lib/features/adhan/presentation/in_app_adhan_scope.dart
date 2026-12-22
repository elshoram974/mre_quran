import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../application/in_app_adhan.dart';

/// Starts the in-app adhan with the app (`InAppAdhan`, iPhone only), and,
/// while it plays, keeps a card at the top of every screen to stop it: the
/// adhan can start over any page, from a tap on its notification.
class InAppAdhanScope extends ConsumerWidget {
  /// Creates the scope around the app's screens.
  const InAppAdhanScope({required this.child, super.key});

  /// The app.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playing = ref.watch(inAppAdhanProvider.select((s) => s.playing));
    final animate = !MediaQuery.disableAnimationsOf(context);
    // The same tree whether or not it plays: the screens under it keep their
    // state.
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        PositionedDirectional(
          top: 0,
          start: 0,
          end: 0,
          child: SafeArea(
            bottom: false,
            child: AnimatedSwitcher(
              duration: animate ? AppTokens.motionMedium : Duration.zero,
              child: playing
                  ? const _PlayingCard(key: ValueKey(#playing))
                  : const SizedBox.shrink(key: ValueKey(#idle)),
            ),
          ),
        ),
      ],
    );
  }
}

class _PlayingCard extends ConsumerWidget {
  const _PlayingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return ContentContainer(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppTokens.spaceMedium),
        child: AppTileCard(
          icon: Icons.volume_up_outlined,
          title: l10n.adhanPlayingNow,
          subtitle: l10n.adhanPlayingStopHint,
          trailing: const Icon(Icons.stop_circle_outlined),
          onTap: () => ref.read(inAppAdhanProvider.notifier).stop(),
        ),
      ),
    );
  }
}
