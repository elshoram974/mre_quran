import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../recitation/application/recitation_controller.dart';
import '../../recitation/presentation/recitation_bar.dart';
import '../application/ayah_selection_provider.dart';
import '../application/reader_immersive_provider.dart';
import '../application/reading_position_provider.dart';
import '../application/recitation_follow.dart';
import 'reader_bar.dart';

/// The controls of a recitation that is playing, paused, loading or failed,
/// over the bottom of the reader, just above the page controls, so the person
/// can pause or stop without opening anything. It is there from the first clip
/// until the recitation is stopped, and only while the reader shows its bars
/// and no ayahs are being chosen (their bar carries the player then). A bar is
/// solid and small: the page is never blurred under it and only a strip of it
/// is covered.
///
/// After the person turned a page by hand, a "follow along" chip above it
/// takes them back to the ayah being recited and the reader follows again.
class ReaderPlaybackLayer extends ConsumerWidget {
  /// Creates the layer.
  const ReaderPlaybackLayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(
      recitationControllerProvider.select((s) => s.isActive),
    );
    final immersive = ref.watch(readerImmersiveProvider);
    final choosing = ref.watch(ayahSelectionProvider.select((s) => s != null));
    final scrubbing = ref.watch(readerScrubberProvider);
    final shown = active && !immersive && !choosing && !scrubbing;
    if (!shown) return const SizedBox.shrink();
    final detached = ref.watch(readerDetachedProvider);
    final recitedPage = ref.watch(recitedPageProvider);
    final page = ref.watch(readingPositionProvider).value;
    final away = detached && recitedPage != null && recitedPage != page;
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        bottom: ReaderPlacePill.extent + AppTokens.spaceSmall,
      ),
      child: Align(
        alignment: AlignmentDirectional.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: ShellNavigation.bottomBarMaxWidth,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppTokens.spaceSmall,
            children: [
              if (away)
                Align(
                  alignment: AlignmentDirectional.center,
                  child: ActionChip(
                    avatar: const Icon(Icons.my_location_rounded),
                    label: Text(context.l10n.readerListenFollow),
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHigh,
                    onPressed: () {
                      ref.read(readerDetachedProvider.notifier).follow();
                      ref
                          .read(readingPositionProvider.notifier)
                          .showPage(recitedPage);
                    },
                  ),
                ),
              const RecitationBar(),
            ],
          ),
        ),
      ),
    );
  }
}
