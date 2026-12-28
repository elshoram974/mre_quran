import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/digits_provider.dart';
import '../application/recitation_controller.dart';
import '../application/recitation_providers.dart';
import '../domain/recitation_prefs.dart';

/// Why a recording could not play, in plain words.
String playerErrorMessage(AppLocalizations l10n, RecitationErrorKind kind) =>
    switch (kind) {
      RecitationErrorKind.offline => l10n.recBarErrorOffline,
      RecitationErrorKind.notFound => l10n.recBarErrorNotFound,
      RecitationErrorKind.busy => l10n.recBarErrorBusy,
      RecitationErrorKind.other => l10n.recBarErrorOther,
    };

/// The icon of "the next recording": it points the way reading goes, right in
/// English and left in Arabic. Material's skip icons do not mirror
/// themselves, so the one to draw is chosen by the text direction.
IconData playerNextIcon(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl
    ? Icons.skip_previous_rounded
    : Icons.skip_next_rounded;

/// The icon of "the recording before": against the way reading goes.
IconData playerPreviousIcon(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl
    ? Icons.skip_next_rounded
    : Icons.skip_previous_rounded;

/// The style of the one primary action of every player: the accent, with the
/// ink the theme pairs with it. Loading keeps the same colours (a spinner in
/// place of the icon), so the button never turns grey and unreadable.
ButtonStyle playerPlayStyle(ColorScheme scheme, double size) =>
    IconButton.styleFrom(
      minimumSize: Size.square(size),
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      disabledBackgroundColor: scheme.primary,
      disabledForegroundColor: scheme.onPrimary,
    );

/// The play and pause button of the players: a spinner while loading, pause
/// while playing, play otherwise (also the retry after an error). [size] is
/// its width and height.
class PlayerPlayPause extends ConsumerWidget {
  /// Creates the button.
  const PlayerPlayPause({super.key, required this.status, required this.size});

  /// What the player is doing.
  final RecitationStatus status;

  /// Width and height.
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.read(recitationControllerProvider.notifier);
    final loading = status == RecitationStatus.loading;
    final playing = status == RecitationStatus.playing;
    final scheme = Theme.of(context).colorScheme;
    final iconSize = size > AppTokens.playButton
        ? AppTokens.iconMedium * 2
        : size < AppTokens.minTarget
        ? AppTokens.iconMedium
        : AppTokens.iconMedium + AppTokens.spaceSmall;
    return IconButton.filled(
      tooltip: loading
          ? l10n.recBarLoading
          : playing
          ? l10n.recBarPause
          : l10n.recBarPlay,
      // Smaller than a touch target, it is drawn that small: the room around
      // it still takes the tap, and a ring around it shows.
      style: size < AppTokens.minTarget
          ? playerPlayStyle(scheme, size).copyWith(
              padding: const WidgetStatePropertyAll(EdgeInsetsDirectional.zero),
            )
          : playerPlayStyle(scheme, size),
      onPressed: loading
          ? null
          : playing
          ? controller.pause
          : controller.resume,
      icon: loading
          ? SizedBox.square(
              dimension: AppTokens.iconMedium,
              child: CircularProgressIndicator(
                strokeWidth: AppTokens.barProgressHeight,
                color: scheme.onPrimary,
              ),
            )
          : Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: iconSize,
            ),
    );
  }
}

/// The transport of the large players: the recording before and after (an ayah
/// or a surah, as the person chose), a few seconds back and forward, and play
/// or pause between them.
class PlayerTransport extends ConsumerWidget {
  /// Creates the row; [playSize] is the play button's width and height.
  const PlayerTransport({
    super.key,
    required this.status,
    required this.playSize,
    this.stepIconSize,
  });

  /// What the player is doing.
  final RecitationStatus status;

  /// The play button's size.
  final double playSize;

  /// The size of the previous and next glyphs, the theme's when null.
  final double? stepIconSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.read(recitationControllerProvider.notifier);
    final digits = ref.watch(digitsFormatterProvider);
    final (seconds, bySurah) = ref.watch(
      recitationPrefsProvider.select(
        (p) => (
          p.value?.skipSeconds ?? RecitationPrefs.defaultSkipSeconds,
          p.value?.stepBySurah ?? false,
        ),
      ),
    );
    final style = IconButton.styleFrom(
      minimumSize: const Size.square(AppTokens.minTarget),
    );
    final jump = Duration(seconds: seconds);
    Widget skip({required bool forward}) => IconButton(
      tooltip: forward
          ? l10n.playerSkipForward(seconds, digits(seconds))
          : l10n.playerSkipBack(seconds, digits(seconds)),
      style: style,
      onPressed: () => controller.skipBy(forward ? jump : -jump),
      icon: PlayerSkipIcon(forward: forward, label: digits(seconds)),
    );
    // Scaled down rather than wrapped, so the row keeps its order on the
    // narrowest phones.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppTokens.spaceSmall,
        children: [
          IconButton(
            tooltip: bySurah ? l10n.playerPreviousSurah : l10n.recBarPrevious,
            style: style,
            onPressed: bySurah
                ? controller.previousSection
                : controller.previous,
            icon: Icon(playerPreviousIcon(context), size: stepIconSize),
          ),
          skip(forward: false),
          PlayerPlayPause(status: status, size: playSize),
          skip(forward: true),
          IconButton(
            tooltip: bySurah ? l10n.playerNextSurah : l10n.recBarNext,
            style: style,
            onPressed: bySurah ? controller.nextSection : controller.next,
            icon: Icon(playerNextIcon(context), size: stepIconSize),
          ),
        ],
      ),
    );
  }
}

/// A turning arrow with the seconds inside it: anticlockwise goes back,
/// clockwise forward, in either language, as on every player. Drawn from one
/// glyph, mirrored, so any number of seconds has its button.
class PlayerSkipIcon extends StatelessWidget {
  const PlayerSkipIcon({super.key, required this.forward, required this.label});

  /// Whether it jumps ahead.
  final bool forward;

  /// The seconds it jumps, as written.
  final String label;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Stack(
      alignment: AlignmentDirectional.center,
      children: [
        Transform.flip(
          flipX: forward,
          child: const Icon(
            Icons.replay_rounded,
            size: AppTokens.skipIcon,
            // The mirroring above is the meaning; the text's direction is not.
            textDirection: TextDirection.ltr,
          ),
        ),
        // In the ring's own middle, which is below the glyph's: its arrow
        // head takes the top. Scaled to it, so any number sits inside.
        const SizedBox.square(dimension: AppTokens.skipIcon),
        Positioned.fill(
          child: Align(
            alignment: const AlignmentDirectional(
              0,
              AppTokens.skipRingDrop / (1 - AppTokens.skipRingHeight),
            ),
            child: FractionallySizedBox(
              widthFactor: AppTokens.skipRingWidth,
              heightFactor: AppTokens.skipRingHeight,
              child: FittedBox(
                child: Text(
                  label,
                  textScaler: TextScaler.noScaling,
                  textHeightBehavior: const TextHeightBehavior(
                    leadingDistribution: TextLeadingDistribution.even,
                  ),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Lets the person choose what the transport's buttons do.
Future<void> showPlayerButtonsSheet(BuildContext context) =>
    AppSheet.show<void>(
      context: context,
      builder: (context) => const _PlayerButtonsSheet(),
    );

class _PlayerButtonsSheet extends ConsumerWidget {
  const _PlayerButtonsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final prefs =
        ref.watch(recitationPrefsProvider).value ?? const RecitationPrefs();
    final notifier = ref.read(recitationPrefsProvider.notifier);
    // Scrolls where large text makes it taller than the sheet.
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTokens.spaceSmall,
        children: [
          AppSheetTitle(l10n.playerButtons, icon: Icons.tune_rounded),
          Text(l10n.playerSkipLength, style: theme.textTheme.titleSmall),
          AppSegmentedControl<int>(
            value: prefs.skipSeconds,
            onChanged: (seconds) =>
                notifier.change((p) => p.copyWith(skipSeconds: seconds)),
            segments: {
              for (final seconds in RecitationPrefs.skipChoices)
                seconds: l10n.playerSeconds(digits(seconds)),
            },
          ),
          Text(l10n.playerStepUnit, style: theme.textTheme.titleSmall),
          AppSegmentedControl<bool>(
            value: prefs.stepBySurah,
            onChanged: (bySurah) =>
                notifier.change((p) => p.copyWith(stepBySurah: bySurah)),
            segments: {false: l10n.playerStepAyah, true: l10n.playerStepSurah},
          ),
        ],
      ),
    );
  }
}
