import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/recitation_controller.dart';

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
        : AppTokens.iconMedium + AppTokens.spaceSmall;
    return IconButton.filled(
      tooltip: loading
          ? l10n.recBarLoading
          : playing
          ? l10n.recBarPause
          : l10n.recBarPlay,
      style: playerPlayStyle(scheme, size),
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
