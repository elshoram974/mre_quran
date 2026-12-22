import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/store_links.dart';
import '../../../core/haptics/haptics.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/sharing/app_share_text.dart';
import '../../../core/sharing/sharer.dart';
import '../../../core/sounds/count_sounds.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_action_strip.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_inert.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_progress_ring.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/keep_screen_awake.dart';
import '../../settings/application/digits_provider.dart';
import '../application/tasbih_providers.dart';
import '../domain/tasbih_state.dart';
import '../domain/tasbih_subject.dart';
import 'tasbih_dhikr_sheet.dart';
import 'tasbih_stats_sheet.dart';

/// The tasbih: a large counter that a tap anywhere on it adds one to, the dhikr
/// it counts, the lap, and what was counted today (`docs/DECISIONS.md` D-181).
///
/// The page is drawn at once and comes alive when the saved counts have been
/// read, so no tap is lost under them.
class TasbihPage extends ConsumerWidget {
  /// Creates the page.
  const TasbihPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(tasbihProvider);
    final state = saved.value ?? const TasbihState();
    return AppPageScaffold(
      title: context.l10n.tasbihTitle,
      loading: saved.isLoading,
      body: KeepScreenAwake(
        enabled: state.keepAwake,
        child: AppInert(
          inert: !saved.hasValue,
          child: _Body(state: state),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.state});

  final TasbihState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final padding = pagePadding(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Beside each other when the window is wide and not tall; one over
        // the other otherwise.
        final side =
            constraints.maxWidth >= 840 ||
            (constraints.maxWidth >= 560 &&
                constraints.maxWidth > constraints.maxHeight * 1.2);
        final controls = _Controls(state: state);
        final counter = _Counter(state: state);
        if (side) {
          return ContentContainer(
            child: Padding(
              padding: padding,
              child: Row(
                spacing: AppTokens.spaceLarge,
                children: [
                  // Never squeezed below what a ring and its labels need: the
                  // counter scrolls instead (a short window, large text).
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, room) => SingleChildScrollView(
                        child: SizedBox(
                          height: math.max(
                            room.maxHeight,
                            _counterMinHeight(context),
                          ),
                          child: counter,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: AppTokens.tasbihPanelWidth,
                    child: SingleChildScrollView(child: controls),
                  ),
                ],
              ),
            ),
          );
        }
        // One over the other: the counter takes the room the controls leave,
        // never less than a ring needs, and the page scrolls when there is
        // less than that (a short window, large text). The controls' height
        // is not guessed: the sliver is told how much of the page is before it.
        return ContentContainer(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: padding,
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(child: controls),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: AppTokens.spaceMedium),
                    ),
                    SliverLayoutBuilder(
                      builder: (context, sliver) {
                        final room =
                            sliver.viewportMainAxisExtent -
                            sliver.precedingScrollExtent -
                            padding.bottom;
                        return SliverToBoxAdapter(
                          child: SizedBox(
                            height: math.max(_counterMinHeight(context), room),
                            child: counter,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The least height the counter is given: a ring and, under it, the lap and
/// the day, whose lines grow with the text size.
double _counterMinHeight(BuildContext context) =>
    AppTokens.tasbihRingMin +
    MediaQuery.textScalerOf(context).scale(AppTokens.tasbihLabelsHeight) +
    AppTokens.spaceLarge;

/// The dhikr counted, the target, and the actions: everything but the count.
class _Controls extends ConsumerWidget {
  const _Controls({required this.state});

  final TasbihState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final notifier = ref.read(tasbihProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DhikrCard(subject: state.subject),
        const SizedBox(height: AppTokens.spaceMedium),
        Semantics(
          container: true,
          label: l10n.tasbihTargetLabel,
          child: AppSegmentedControl<TasbihTarget>(
            segments: {
              for (final target in TasbihTarget.values)
                target: target.size == null
                    ? l10n.tasbihTargetFree
                    : digits(target.size!),
            },
            value: state.target,
            onChanged: notifier.setTarget,
          ),
        ),
        const SizedBox(height: AppTokens.spaceMedium),
        AppActionStrip(
          actions: [
            AppStripAction(
              icon: Icons.undo,
              label: l10n.tasbihUndo,
              onTap: state.canUndo ? notifier.undo : null,
            ),
            AppStripAction(
              icon: Icons.restart_alt,
              label: l10n.tasbihReset,
              onTap: state.count > 0
                  ? () => unawaited(_reset(context, ref))
                  : null,
            ),
            AppStripAction(
              icon: Icons.ios_share_outlined,
              label: l10n.tasbihShare,
              onTap: state.count > 0
                  ? () => unawaited(_share(context, ref))
                  : null,
            ),
            AppStripAction(
              icon: Icons.bar_chart_outlined,
              label: l10n.tasbihStats,
              onTap: () => unawaited(showTasbihStats(context)),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    // The sheet's main button keeps the count; starting again is the quieter
    // one, as it throws the count away.
    final again = await AppConfirmSheet.show(
      context: context,
      title: l10n.tasbihResetTitle,
      message: l10n.tasbihResetMessage,
      confirmLabel: l10n.tasbihReset,
      cancelLabel: l10n.tasbihResetKeep,
      icon: Icons.restart_alt_rounded,
      destructive: true,
    );
    if (again && context.mounted) ref.read(tasbihProvider.notifier).reset();
  }

  Future<void> _share(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final digits = ref.read(digitsFormatterProvider);
    final message = appShareMessage(
      l10n,
      ref.read(storeLinksProvider),
      l10n.tasbihShareMessage(
        state.subject.isFree ? l10n.tasbihTitle : state.subject.text,
        digits(state.count),
      ),
      rightToLeft: l10n.localeName == 'ar',
    );
    try {
      await ref.read(sharerProvider).shareText(message);
    } on Object {
      messenger?.showSnackBar(AppSnackBar(l10n.shareFailed));
    }
  }
}

/// The dhikr counted: touch to choose another or write one.
class _DhikrCard extends StatelessWidget {
  const _DhikrCard({required this.subject});

  final TasbihSubject subject;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final words = subject.isFree ? l10n.tasbihFreeName : subject.text;
    return Semantics(
      button: true,
      label: '${l10n.tasbihChooseDhikr}: $words',
      excludeSemantics: true,
      onTap: () => unawaited(showTasbihDhikrChooser(context)),
      child: AppCard(
        padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
        onTap: () => unawaited(showTasbihDhikrChooser(context)),
        child: Row(
          spacing: AppTokens.spaceMedium,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppTokens.spaceTiny,
                children: [
                  Text(
                    words,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(
                    l10n.tasbihChooseHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.edit_outlined,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// The counting area: the ring with the count, and the lap and the day under
/// it. A touch anywhere on it counts one.
class _Counter extends ConsumerStatefulWidget {
  const _Counter({required this.state});

  final TasbihState state;

  @override
  ConsumerState<_Counter> createState() => _CounterState();
}

class _CounterState extends ConsumerState<_Counter> {
  bool _pressed = false;

  void _count() {
    final result = ref.read(tasbihProvider.notifier).tap();
    if (result == null) return;
    // A tick for each count, a firmer pulse when a lap is done, and a double
    // one when the day's goal is reached; the sounds of the same three, when
    // counting sounds are on in the settings or for the tasbih itself.
    final here = widget.state.sound;
    unawaited(
      result.goalReached
          ? Haptics.celebrate()
          : result.lapDone
          ? Haptics.step()
          : Haptics.tick(),
    );
    unawaited(
      result.goalReached
          ? CountSounds.done(here: here)
          : result.lapDone
          ? CountSounds.step(here: here)
          : CountSounds.tick(here: here),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = widget.state;
    final digits = ref.watch(digitsFormatterProvider);
    final today = state.today(ref.watch(tasbihDayProvider)());
    final still = MediaQuery.disableAnimationsOf(context);
    final full = state.progress >= 1;
    final lap = state.lap;
    return Semantics(
      button: true,
      label: l10n.tasbihCountLabel(digits(state.count)),
      onTap: _count,
      excludeSemantics: true,
      child: GestureDetector(
        key: const ValueKey('tasbihCounter'),
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) {
          setState(() => _pressed = true);
          _count();
        },
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // The labels take the height they need and the ring what is left,
            // up to its largest, so nothing is guessed and nothing overflows.
            Flexible(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final ring = math.max(
                    0.0,
                    math.min(
                      AppTokens.tasbihRingMax,
                      math.min(constraints.maxWidth, constraints.maxHeight),
                    ),
                  );
                  return AnimatedScale(
                    scale: _pressed && !still ? AppTokens.pressScale : 1,
                    duration: still ? Duration.zero : AppTokens.motionPress,
                    child: AppProgressRing(
                      value: state.progress,
                      size: ring,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.all(
                          AppTokens.spaceLarge,
                        ),
                        // Scaled down with the ring, never overflowing it.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                digits(state.inLap),
                                style: theme.textTheme.displayLarge?.copyWith(
                                  color: full
                                      ? scheme.onPrimary
                                      : scheme.onSurface,
                                ),
                              ),
                              if (lap != null)
                                Text(
                                  l10n.tasbihOutOf(digits(lap)),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: full
                                        ? scheme.onPrimary
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppTokens.spaceLarge),
            if (lap != null)
              Text(
                l10n.tasbihLapsDone(state.laps, digits(state.laps)),
                style: theme.textTheme.titleSmall,
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: AppTokens.spaceTiny),
            Text(
              state.goal > 0
                  ? '${l10n.tasbihToday(digits(today))} '
                        '${l10n.tasbihOutOf(digits(state.goal))}'
                  : l10n.tasbihToday(digits(today)),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
