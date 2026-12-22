import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../../core/widgets/app_stepper.dart';
import '../../../core/widgets/app_switch_tile.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/application/settings_provider.dart';
import '../application/tasbih_providers.dart';
import '../domain/tasbih_state.dart';

/// Opens the sheet of the tasbih's statistics and options: what was counted
/// today and on each of the last seven days, the days in a row, the daily goal
/// and keeping the screen on. All of it is kept on this phone only.
Future<void> showTasbihStats(BuildContext context) => AppSheet.show<void>(
  context: context,
  expandable: true,
  builder: (context) => const _StatsSheet(),
);

/// How much a step of the daily goal is.
const int _goalStep = 100;

class _StatsSheet extends ConsumerWidget {
  const _StatsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final state = ref.watch(tasbihProvider).value ?? const TasbihState();
    final notifier = ref.read(tasbihProvider.notifier);
    final today = ref.watch(tasbihDayProvider)();
    final total = state.today(today);
    final streak = state.streak(today);
    // On for all counting: the tasbih's own switch then has nothing to add.
    final soundsEverywhere = ref.watch(
      settingsProvider.select((value) => value.value?.countingSounds ?? false),
    );
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        AppTokens.spaceTiny,
        AppTokens.gutterCompact,
        AppTokens.sheetEndPadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetTitle(l10n.tasbihStats, icon: Icons.insights_outlined),
          const SizedBox(height: AppTokens.spaceLarge),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppTokens.spaceMedium,
              children: [
                Expanded(
                  child: _Figure(
                    label: l10n.tasbihTodayLabel,
                    value: digits(total),
                  ),
                ),
                Expanded(
                  child: _Figure(
                    label: l10n.tasbihStreak,
                    value: l10n.tasbihStreakDays(streak, digits(streak)),
                  ),
                ),
              ],
            ),
          ),
          if (state.goal > 0 && total >= state.goal) ...[
            const SizedBox(height: AppTokens.spaceMedium),
            AppNotice(l10n.tasbihGoalReached, confirmed: true),
          ],
          const SizedBox(height: AppTokens.spaceLarge),
          AppSectionHeader(title: l10n.tasbihLastWeek),
          _Week(days: state.lastDays(today), goal: state.goal),
          const SizedBox(height: AppTokens.spaceLarge),
          AppSectionHeader(title: l10n.tasbihGoal),
          AppStepper(
            label: state.goal == 0
                ? l10n.tasbihGoalOff
                : l10n.tasbihGoalValue(digits(state.goal)),
            decreaseLabel: l10n.tasbihGoalLess,
            increaseLabel: l10n.tasbihGoalMore,
            onDecrease: state.goal == 0
                ? null
                : () => notifier.setGoal(
                    state.goal <= _goalStep ? 0 : state.goal - _goalStep,
                  ),
            onIncrease: state.goal >= TasbihState.maxGoal
                ? null
                : () => notifier.setGoal(
                    state.goal == 0 ? _goalStep : state.goal + _goalStep,
                  ),
            highlighted: state.goal > 0,
          ),
          const SizedBox(height: AppTokens.spaceLarge),
          AppSwitchTile(
            value: state.sound || soundsEverywhere,
            onChanged: soundsEverywhere ? null : notifier.setSound,
            title: l10n.tasbihSound,
            subtitle: soundsEverywhere
                ? l10n.tasbihSoundFromSettings
                : l10n.tasbihSoundHint,
            icon: Icons.volume_up_outlined,
          ),
          const SizedBox(height: AppTokens.spaceLarge),
          AppSwitchTile(
            value: state.keepAwake,
            onChanged: notifier.setKeepAwake,
            title: l10n.tasbihKeepAwake,
            subtitle: l10n.tasbihKeepAwakeHint,
            icon: Icons.light_mode_outlined,
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          Text(
            l10n.tasbihOnThisPhone,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// A number with its name under it.
class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: AppCard(
        padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
        child: Column(
          children: [
            Text(
              value,
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTokens.spaceTiny),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// The last seven days as bars, the oldest first, each as tall as its count
/// against the biggest of the week (or the goal, when it is bigger), with the
/// day's weekday and count under it.
class _Week extends ConsumerWidget {
  const _Week({required this.days, required this.goal});

  final List<({String day, int count})> days;
  final int goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final digits = ref.watch(digitsFormatterProvider);
    final locale = Localizations.localeOf(context).toString();
    final still = MediaQuery.disableAnimationsOf(context);
    var biggest = goal;
    for (final day in days) {
      if (day.count > biggest) biggest = day.count;
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: AppTokens.spaceSmall,
      children: [
        for (final day in days)
          Expanded(
            child: Semantics(
              container: true,
              label:
                  '${DateFormat.EEEE(locale).format(DateTime.parse(day.day))}: '
                  '${digits(day.count)}',
              excludeSemantics: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    digits(day.count),
                    style: theme.textTheme.labelSmall,
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                  ),
                  const SizedBox(height: AppTokens.spaceTiny),
                  SizedBox(
                    height: AppTokens.tasbihBarMax,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: AnimatedContainer(
                        duration: still
                            ? Duration.zero
                            : AppTokens.motionMedium,
                        height: biggest == 0
                            ? AppTokens.spaceTiny
                            : (AppTokens.tasbihBarMax * day.count / biggest)
                                  .clamp(
                                    AppTokens.spaceTiny,
                                    AppTokens.tasbihBarMax,
                                  ),
                        decoration: BoxDecoration(
                          color: day.count == 0
                              ? scheme.surfaceContainerHighest
                              : scheme.primary,
                          borderRadius: BorderRadius.circular(
                            AppTokens.spaceTiny,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceTiny),
                  Text(
                    DateFormat.E(locale).format(DateTime.parse(day.day)),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
