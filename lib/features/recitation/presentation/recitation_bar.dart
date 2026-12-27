import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../mushaf/application/recitation_follow.dart';
import '../../mushaf/presentation/reader_bar.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/recitation_controller.dart';
import '../application/recitation_providers.dart';
import '../domain/recitation_prefs.dart';
import '../domain/reciter.dart';
import 'player_controls.dart';
import 'recitation_picker_sheet.dart';

/// The recitation controls, over the reader.
///
/// With nothing playing and an ayah [selected] it offers to listen from it:
/// the reciter, whether to stop at that ayah or go on to the end of the
/// surah, and one big button. While something is queued it is the player:
/// previous, play or pause, next, the progress of the clip, the reciter,
/// following the reciter, repeat, speed and stop. A [dense] bar with an ayah
/// [selected] while
/// something is queued keeps the
/// offer to listen, which replaces what plays, over a short player of it
/// (previous, play or pause, next, stop). A recording that cannot be played says why, with a
/// retry. Nothing shows when nothing plays and no ayah is selected.
class RecitationBar extends ConsumerWidget {
  /// Creates the bar; [selected] is the Mushaf edition's selected ayah.
  const RecitationBar({
    super.key,
    this.selected,
    this.selectedEnd,
    this.dense = false,
    this.docked = false,
  });

  /// Whether it sits in the reader's bottom row, as tall as the page pills.
  final bool docked;

  /// The ayah the reader has selected, or null.
  final AyahRef? selected;

  /// The last ayah of a selected range that starts at [selected] (the Mushaf
  /// edition's numbering). Listening then plays exactly that range, and there
  /// is no mode to choose.
  final AyahRef? selectedEnd;

  /// A short, one-row form of the offer to listen, for when another bar is on
  /// screen with it (the selection bar): the reciter, the listen button and
  /// the mode folded into one small button. The player is the same.
  final bool dense;

  /// Repeat counts a tap goes through; the last one is without end.
  static const List<int> repeatSteps = <int>[
    1,
    2,
    3,
    5,
    RecitationPrefs.maxRepeat,
  ];

  /// Speeds a tap goes through.
  static const List<double> speedSteps = <double>[0.75, 1, 1.25, 1.5];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(
      recitationControllerProvider.select((state) => state.status),
    );
    final idle = status == RecitationStatus.idle;
    final ayah = selected;
    if (idle && ayah == null) return const SizedBox.shrink();
    // The width is the parent's to set (the reader's layers keep it to
    // `ShellNavigation.bottomBarMaxWidth`).
    return Semantics(
      container: true,
      child: ReaderFloatingSurface(
        padding: EdgeInsetsDirectional.zero,
        // A pill holds one row; more rows get the corners of a card.
        shape: docked
            ? const StadiumBorder()
            : const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(AppTokens.radiusCard),
                ),
              ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= AppTokens.playerOneRowMinWidth;
            if (ayah == null || (!idle && !dense)) {
              return _PlayerPanel(wide: wide, docked: docked);
            }
            final offer = _IdlePanel(
              ayah: ayah,
              end: selectedEnd == ayah ? null : selectedEnd,
              wide: wide,
              dense: dense,
            );
            if (idle) return offer;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Progress(),
                offer,
                const Divider(height: 1),
                const _ShortPlayer(),
              ],
            );
          },
        ),
      ),
    );
  }
}

const EdgeInsetsDirectional _panelPadding = EdgeInsetsDirectional.fromSTEB(
  AppTokens.spaceMedium,
  AppTokens.spaceSmall,
  AppTokens.spaceMedium,
  AppTokens.spaceSmall,
);

/// Nothing is playing and an ayah is selected: listen from it.
class _IdlePanel extends ConsumerWidget {
  const _IdlePanel({
    required this.ayah,
    required this.end,
    required this.wide,
    required this.dense,
  });

  final AyahRef ayah;
  final AyahRef? end;
  final bool wide;
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final toEnd = ref.watch(
      recitationPrefsProvider.select(
        (prefs) => prefs.value?.continueToEnd ?? true,
      ),
    );
    final reciter = ref.watch(currentReciterProvider);
    void flip() => ref
        .read(recitationPrefsProvider.notifier)
        .change((prefs) => prefs.copyWith(continueToEnd: !toEnd));
    final last = end;
    Future<void> play() async {
      final controller = ref.read(recitationControllerProvider.notifier);
      if (last != null) {
        // The recordings are numbered as Hafs: an edition's ayah may be two
        // of Hafs's.
        final map = await ref.read(clipMapProvider.future);
        final from = map.hafsOf(ayah).first;
        final to = map.hafsOf(last).last;
        await controller.playSpan(
          from: from,
          to: to,
          fromHalf: map.halfOf(ayah, from),
          toHalf: map.halfOf(last, to),
        );
      } else if (toEnd) {
        await controller.playFromAyah(ayah);
      } else {
        await controller.playAyah(ayah);
      }
    }

    final mode = Semantics(
      label: l10n.recBarModeLabel,
      container: true,
      child: AppSegmentedControl<bool>(
        segments: {false: l10n.recBarAyahOnly, true: l10n.recBarToEnd},
        value: toEnd,
        onChanged: (value) => ref
            .read(recitationPrefsProvider.notifier)
            .change((prefs) => prefs.copyWith(continueToEnd: value)),
      ),
    );
    final listen = FilledButton.icon(
      style: FilledButton.styleFrom(
        minimumSize: const Size(AppTokens.minTarget, AppTokens.playButton),
      ),
      onPressed: play,
      icon: const Icon(Icons.play_arrow_rounded),
      label: Text(l10n.recBarListen),
    );
    final chip = RecitationReciterChip(reciter: reciter);
    if (dense) {
      final modeName = toEnd ? l10n.recBarToEnd : l10n.recBarAyahOnly;
      return Padding(
        padding: _panelPadding,
        child: Row(
          children: [
            Flexible(child: chip),
            const SizedBox(width: AppTokens.spaceSmall),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.square(AppTokens.minTarget),
              ),
              onPressed: play,
              child: Text(l10n.recBarListen),
            ),
            if (last == null)
              Semantics(
                label: l10n.recBarModeLabel,
                value: modeName,
                button: true,
                excludeSemantics: true,
                onTap: flip,
                child: IconButton(
                  tooltip: modeName,
                  style: _targetStyle,
                  onPressed: flip,
                  icon: Icon(
                    toEnd
                        ? Icons.playlist_play_rounded
                        : Icons.looks_one_outlined,
                  ),
                ),
              ),
          ],
        ),
      );
    }
    return Padding(
      padding: _panelPadding,
      child: wide
          ? Row(
              children: [
                Flexible(child: chip),
                const SizedBox(width: AppTokens.spaceSmall),
                if (last == null) Expanded(child: mode) else const Spacer(),
                const SizedBox(width: AppTokens.spaceSmall),
                listen,
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: chip,
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceSmall),
                    listen,
                  ],
                ),
                if (last == null) ...[
                  const SizedBox(height: AppTokens.spaceSmall),
                  mode,
                ],
              ],
            ),
    );
  }
}

/// Something is queued: the player.
class _PlayerPanel extends ConsumerWidget {
  const _PlayerPanel({required this.wide, required this.docked});

  final bool wide;
  final bool docked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final status = ref.watch(
      recitationControllerProvider.select((state) => state.status),
    );
    final error = ref.watch(
      recitationControllerProvider.select((state) => state.error),
    );
    final Reciter current = ref.watch(currentReciterProvider);
    final Reciter? playingReciter = ref.watch(
      recitationControllerProvider.select((s) => s.item?.reciter),
    );
    final reciter = playingReciter ?? current;
    final controller = ref.read(recitationControllerProvider.notifier);
    final bySurah = _bySurah(ref);
    final failed = status == RecitationStatus.error;

    final chip = RecitationReciterChip(reciter: reciter);
    final stop = IconButton(
      tooltip: l10n.recBarStop,
      style: _targetStyle,
      onPressed: controller.stop,
      icon: const Icon(Icons.close_rounded),
    );
    final transport = <Widget>[
      IconButton(
        tooltip: bySurah ? l10n.playerPreviousSurah : l10n.recBarPrevious,
        style: _targetStyle,
        onPressed: bySurah ? controller.previousSection : controller.previous,
        icon: Icon(playerPreviousIcon(context)),
      ),
      PlayerPlayPause(status: status, size: AppTokens.playButton),
      IconButton(
        tooltip: bySurah ? l10n.playerNextSurah : l10n.recBarNext,
        style: _targetStyle,
        onPressed: bySurah ? controller.nextSection : controller.next,
        icon: Icon(playerNextIcon(context)),
      ),
    ];
    const follow = _FollowButton();
    const repeat = RecitationRepeatButton();
    const speed = RecitationSpeedButton();
    final problem = failed
        ? _ErrorLine(
            stacked: !wide,
            kind: error ?? RecitationErrorKind.other,
            onRetry: controller.resume,
          )
        : null;

    final Widget body;
    if (wide) {
      body = Row(
        children: problem != null
            ? [
                Flexible(child: chip),
                const SizedBox(width: AppTokens.spaceSmall),
                Expanded(child: problem),
                stop,
              ]
            // Two equal sides keep the transport in the middle.
            : [
                Expanded(
                  child: Row(
                    children: [
                      follow,
                      Flexible(child: chip),
                    ],
                  ),
                ),
                ...transport,
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [repeat, speed, stop],
                  ),
                ),
              ],
      );
    } else {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: chip,
                ),
              ),
              if (problem == null) follow,
              stop,
            ],
          ),
          if (problem != null)
            problem
          else
            Row(
              children: [
                repeat,
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: transport,
                  ),
                ),
                speed,
              ],
            ),
        ],
      );
    }
    // The line of how far it has played runs along the foot, between the
    // rounded corners.
    return Stack(
      children: [
        Padding(
          padding: docked
              ? const EdgeInsetsDirectional.symmetric(
                  horizontal: AppTokens.spaceMedium,
                  vertical: AppTokens.spaceHairline,
                )
              : _panelPadding,
          child: body,
        ),
        const PositionedDirectional(
          start: AppTokens.radiusSheet,
          end: AppTokens.radiusSheet,
          bottom: 0,
          child: _Progress(),
        ),
      ],
    );
  }
}

/// On, the Mushaf turns its pages with the reciter; a tap switches it off, or
/// on again and back to the ayah being recited.
class _FollowButton extends ConsumerWidget {
  const _FollowButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final following = !ref.watch(readerDetachedProvider);
    return IconButton.filledTonal(
      tooltip: context.l10n.readerFollowReciter,
      style: _targetStyle,
      isSelected: following,
      onPressed: () {
        final detached = ref.read(readerDetachedProvider.notifier);
        if (following) {
          detached.stop();
        } else {
          unawaited(detached.catchUp());
        }
      },
      icon: const Icon(Icons.auto_stories_outlined),
      selectedIcon: const Icon(Icons.auto_stories_rounded),
    );
  }
}

/// Whether previous and next go a surah at a time, as the person chose.
bool _bySurah(WidgetRef ref) => ref.watch(
  recitationPrefsProvider.select((p) => p.value?.stepBySurah ?? false),
);

/// What is queued, in one row, under the offer to listen to a selection.
class _ShortPlayer extends ConsumerWidget {
  const _ShortPlayer();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final status = ref.watch(
      recitationControllerProvider.select((state) => state.status),
    );
    final error = ref.watch(
      recitationControllerProvider.select((state) => state.error),
    );
    final controller = ref.read(recitationControllerProvider.notifier);
    final bySurah = _bySurah(ref);
    final stop = IconButton(
      tooltip: l10n.recBarStop,
      style: _targetStyle,
      onPressed: controller.stop,
      icon: const Icon(Icons.close_rounded),
    );
    return Padding(
      padding: _panelPadding,
      child: status == RecitationStatus.error
          ? Row(
              children: [
                Expanded(
                  child: _ErrorLine(
                    stacked: true,
                    kind: error ?? RecitationErrorKind.other,
                    onRetry: controller.resume,
                  ),
                ),
                stop,
              ],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: bySurah
                      ? l10n.playerPreviousSurah
                      : l10n.recBarPrevious,
                  style: _targetStyle,
                  onPressed: bySurah
                      ? controller.previousSection
                      : controller.previous,
                  icon: Icon(playerPreviousIcon(context)),
                ),
                PlayerPlayPause(status: status, size: AppTokens.minTarget),
                IconButton(
                  tooltip: bySurah ? l10n.playerNextSurah : l10n.recBarNext,
                  style: _targetStyle,
                  onPressed: bySurah ? controller.nextSection : controller.next,
                  icon: Icon(playerNextIcon(context)),
                ),
                stop,
              ],
            ),
    );
  }
}

final ButtonStyle _targetStyle = IconButton.styleFrom(
  minimumSize: const Size.square(AppTokens.minTarget),
);

/// The thin line of how far the surah being heard has played.
class _Progress extends ConsumerWidget {
  const _Progress();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (position, duration) = ref.watch(
      recitationControllerProvider.select(
        (s) => (s.sectionPosition, s.sectionDuration),
      ),
    );
    final total = duration?.inMilliseconds ?? 0;
    final value = total <= 0
        ? 0.0
        : (position.inMilliseconds / total).clamp(0.0, 1.0);
    return Semantics(
      label: context.l10n.recBarProgress,
      value: '${(value * 100).round()}%',
      child: LinearProgressIndicator(
        value: value,
        minHeight: AppTokens.barProgressHeight,
      ),
    );
  }
}

/// A short word on a button: its [label] to the eye, [semantics] to a screen
/// reader.
class _ValueButton extends StatelessWidget {
  const _ValueButton({
    required this.icon,
    required this.label,
    required this.semantics,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final String semantics;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      onTap: onPressed,
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size.square(AppTokens.minTarget),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppTokens.spaceTiny,
          ),
        ),
        onPressed: onPressed,
        // The icon says which of the two numbers this is.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: AppTokens.miniPlayerMaxScale,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: AppTokens.iconInButton),
              Text(label, maxLines: 1, softWrap: false),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Repeat each ayah: 1, 2, 3, 5, without end.
class RecitationRepeatButton extends ConsumerWidget {
  const RecitationRepeatButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final repeat = ref.watch(
      recitationPrefsProvider.select(
        (prefs) => prefs.value?.repeat ?? RecitationPrefs.defaultRepeat,
      ),
    );
    final forever = repeat >= RecitationPrefs.maxRepeat;
    final label = forever ? '∞' : l10n.recBarRepeatTimes(digits('$repeat'));
    final spoken = forever
        ? l10n.recBarRepeatForever
        : l10n.recBarRepeatTimes(digits('$repeat'));
    return _ValueButton(
      icon: Icons.repeat_rounded,
      label: label,
      semantics: l10n.recBarRepeatLabel(spoken),
      tooltip: l10n.recBarRepeatTooltip,
      onPressed: () {
        final next = RecitationBar.repeatSteps.firstWhere(
          (step) => step > repeat,
          orElse: () => RecitationBar.repeatSteps.first,
        );
        ref.read(recitationControllerProvider.notifier).setRepeat(next);
      },
    );
  }
}

/// Playback speed: 0.75, 1, 1.25, 1.5.
class RecitationSpeedButton extends ConsumerWidget {
  const RecitationSpeedButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final speed = ref.watch(
      recitationPrefsProvider.select(
        (prefs) => prefs.value?.speed ?? RecitationPrefs.defaultSpeed,
      ),
    );
    final shown = l10n.recBarSpeedValue(digits(_plain(speed)));
    return _ValueButton(
      icon: Icons.speed_rounded,
      label: shown,
      semantics: l10n.recBarSpeedLabel(shown),
      tooltip: l10n.recBarSpeedTooltip,
      onPressed: () {
        final next = RecitationBar.speedSteps.firstWhere(
          (step) => step > speed,
          orElse: () => RecitationBar.speedSteps.first,
        );
        ref.read(recitationControllerProvider.notifier).setSpeed(next);
      },
    );
  }

  /// 1.0 as "1", 1.25 as "1.25".
  static String _plain(double value) =>
      value == value.roundToDouble() ? '${value.round()}' : '$value';
}

/// The reciter's name; tap to change it.
class RecitationReciterChip extends StatelessWidget {
  const RecitationReciterChip({super.key, required this.reciter});

  final Reciter reciter;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final name = reciter.name(Localizations.localeOf(context).languageCode);
    return Tooltip(
      message: l10n.recBarReciterTooltip,
      child: Semantics(
        button: true,
        label: l10n.recBarReciterLabel(name),
        excludeSemantics: true,
        onTap: () => showReciterPicker(context),
        child: Material(
          color: scheme.surfaceContainerHigh,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => showReciterPicker(context),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppTokens.minTarget),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppTokens.spaceMedium,
                  AppTokens.spaceSmall,
                  AppTokens.spaceSmall,
                  AppTokens.spaceSmall,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Always one line: a name never breaks apart.
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceHairline),
                    Icon(
                      Icons.arrow_drop_down_rounded,
                      color: scheme.onSurfaceVariant,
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

/// Why a recording could not play, in plain words, with a retry.
class _ErrorLine extends StatelessWidget {
  const _ErrorLine({
    required this.kind,
    required this.onRetry,
    required this.stacked,
  });

  final RecitationErrorKind kind;
  final VoidCallback onRetry;

  /// Whether the retry goes under the message, not beside it.
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final message = switch (kind) {
      RecitationErrorKind.offline => l10n.recBarErrorOffline,
      RecitationErrorKind.notFound => l10n.recBarErrorNotFound,
      RecitationErrorKind.busy => l10n.recBarErrorBusy,
      RecitationErrorKind.other => l10n.recBarErrorOther,
    };
    final retry = FilledButton.tonal(
      style: FilledButton.styleFrom(
        minimumSize: const Size(AppTokens.minTarget, AppTokens.minTarget),
      ),
      onPressed: onRetry,
      child: Text(l10n.recBarRetry),
    );
    final notice = AppNotice(message, error: true);
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          notice,
          const SizedBox(height: AppTokens.spaceSmall),
          Align(alignment: AlignmentDirectional.centerEnd, child: retry),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: notice),
        const SizedBox(width: AppTokens.spaceSmall),
        retry,
      ],
    );
  }
}
