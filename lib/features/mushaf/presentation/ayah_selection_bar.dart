import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/widgets/app_snack_bar.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../../recitation/presentation/recitation_bar.dart';
import '../../settings/application/digits_provider.dart';
import '../application/ayah_selection_provider.dart';
import 'ayah_share_format.dart';
import 'ayah_share_sheet.dart';

/// Lays the [AyahSelectionBar] over the reader where it hides nothing the
/// person is choosing: at the bottom, and at the top once they tap in the
/// lower half of the screen, so an ayah near the bottom can be reached. It
/// watches taps without taking them.
class AyahSelectionLayer extends ConsumerStatefulWidget {
  /// Creates the layer; the bar keeps [top] and [bottom] clear of the
  /// screen's edges.
  const AyahSelectionLayer({
    super.key,
    required this.top,
    required this.bottom,
  });

  /// Room left above the bar when it sits at the top.
  final double top;

  /// Room left under the bar when it sits at the bottom.
  final double bottom;

  @override
  ConsumerState<AyahSelectionLayer> createState() => _AyahSelectionLayerState();
}

class _AyahSelectionLayerState extends ConsumerState<AyahSelectionLayer> {
  bool _atTop = false;
  final GlobalKey _bars = GlobalKey();

  /// Whether the bars should sit at the top for a tap at [dy] of [height]:
  /// away from the tap, taking the real height of the bars into account, so
  /// a tall stack (large text, a short window) never lies over the ayah
  /// tapped when the other end is clear.
  bool _topFor(double dy, double height) {
    final box = _bars.currentContext?.findRenderObject() as RenderBox?;
    final stack = box != null && box.hasSize ? box.size.height : 0.0;
    var atTop = dy > height / 2;
    final coversTop = dy < widget.top + stack;
    final coversBottom = dy > height - widget.bottom - stack;
    if (atTop && coversTop && !coversBottom) atTop = false;
    if (!atTop && coversBottom && !coversTop) atTop = true;
    return atTop;
  }

  @override
  Widget build(BuildContext context) {
    final choosing = ref.watch(ayahSelectionProvider) != null;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppTokens.motionMedium;
    return LayoutBuilder(
      builder: (context, constraints) => Listener(
        // Sees every tap on the page, and lets it through.
        behavior: HitTestBehavior.translucent,
        onPointerDown: (event) {
          if (!choosing) return;
          final atTop = _topFor(event.localPosition.dy, constraints.maxHeight);
          if (atTop != _atTop) setState(() => _atTop = atTop);
        },
        child: IgnorePointer(
          ignoring: !choosing,
          child: AnimatedOpacity(
            opacity: choosing ? 1 : 0,
            duration: duration,
            child: AnimatedAlign(
              duration: duration,
              curve: Curves.easeOutCubic,
              alignment: _atTop
                  ? AlignmentDirectional.topCenter
                  : AlignmentDirectional.bottomCenter,
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  top: widget.top,
                  bottom: widget.bottom,
                  start: 12,
                  end: 12,
                ),
                child: _ChoosingBars(key: _bars),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The selection bar with the recitation bar under it: listening is one tap
/// from choosing, from the first ayah chosen.
class _ChoosingBars extends ConsumerWidget {
  const _ChoosingBars({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (first, last) = ref.watch(
      ayahSelectionProvider.select((s) => (s?.range.start, s?.range.end)),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: ShellNavigation.bottomBarMaxWidth,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTokens.spaceSmall,
        children: [
          const AyahSelectionBar(),
          if (first != null &&
              ref.watch(featuresProvider).has(AppFeature.readerListening))
            RecitationBar(selected: first, selectedEnd: last, dense: true),
        ],
      ),
    );
  }
}

/// The bar of the ayahs being chosen, on one row: how many and from where to
/// where, a hint to tap the last one, and copy, share and cancel. Nothing
/// shows while no ayahs are chosen.
class AyahSelectionBar extends ConsumerWidget {
  /// Creates the bar.
  const AyahSelectionBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selection = ref.watch(ayahSelectionProvider);
    if (selection == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final texts = selection.texts;
    final range = selection.range;
    final count = AyahOrder.of(texts).length(range);
    final messenger = ScaffoldMessenger.maybeOf(context);

    Future<void> copy() async {
      await Clipboard.setData(
        ClipboardData(text: ayahShareText(context, texts, range, digits)),
      );
      ref.read(ayahSelectionProvider.notifier).clear();
      messenger?.showSnackBar(AppSnackBar(l10n.ayahsCopied));
    }

    Future<void> share() async {
      final root = Navigator.of(context, rootNavigator: true).context;
      ref.read(ayahSelectionProvider.notifier).clear();
      await showAyahShare(root, texts, range);
    }

    final sharing = ref.watch(featuresProvider).has(AppFeature.ayahSharing);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: ShellNavigation.bottomBarMaxWidth,
      ),
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Material(
          color: theme.colorScheme.surfaceContainerLowest,
          elevation: 3,
          shadowColor: theme.colorScheme.shadow.withValues(alpha: 0.35),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusCard),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppTokens.cardPadding,
              AppTokens.spaceSmall,
              AppTokens.spaceTiny,
              AppTokens.spaceSmall,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l10n.selectionCount(count, digits(count))} · '
                        '${rangePlace(context, texts, range, digits)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        l10n.selectionHint,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: muted,
                      ),
                    ],
                  ),
                ),
                if (sharing)
                  IconButton(
                    tooltip: l10n.copyText,
                    onPressed: copy,
                    icon: const Icon(Icons.copy_outlined),
                  ),
                if (sharing)
                  IconButton.filled(
                    tooltip: l10n.shareAyah,
                    // Said here, or the theme's icon colour greys the icon.
                    style: IconButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                    ),
                    onPressed: share,
                    icon: const Icon(Icons.share_outlined),
                  ),
                IconButton(
                  tooltip: l10n.cancelSelection,
                  onPressed: () =>
                      ref.read(ayahSelectionProvider.notifier).clear(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
