import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../application/last_played_provider.dart';
import '../application/recitation_controller.dart';
import 'sleep_timer_sheet.dart';

/// Two big tiles for the two ways people listen without looking: the car,
/// and falling asleep.
///
/// Each continues the last recitation first when nothing plays; with none yet,
/// car mode offers al-Fatiha and a sleep time starts it.
class ListenQuickModes extends ConsumerWidget {
  /// Creates the tiles.
  const ListenQuickModes({super.key});

  /// Starts the last played when nothing plays and something was played.
  void _resumeIfIdle(WidgetRef ref) {
    final idle = !ref.read(recitationControllerProvider).isActive;
    if (idle && ref.read(lastPlayedProvider).value != null) {
      ref.read(recitationControllerProvider.notifier).resumeLastPlayed();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final features = ref.watch(featuresProvider);
    final car = features.has(AppFeature.carMode);
    final sleep = features.has(AppFeature.sleepTimer);
    return Row(
      children: [
        if (car)
          Expanded(
            child: _ModeTile(
              key: const ValueKey('modeCar'),
              icon: Icons.directions_car_rounded,
              label: l10n.listenModeCar,
              spoken: l10n.listenModeCarLabel,
              onTap: () {
                _resumeIfIdle(ref);
                context.push(AppRoute.listenCar.path);
              },
            ),
          ),
        if (car && sleep) const SizedBox(width: AppTokens.spaceSmall),
        if (sleep)
          Expanded(
            child: _ModeTile(
              key: const ValueKey('modeSleep'),
              icon: Icons.bedtime_rounded,
              label: l10n.listenModeSleep,
              spoken: l10n.listenModeSleepLabel,
              onTap: () {
                _resumeIfIdle(ref);
                showSleepTimerSheet(context);
              },
            ),
          ),
      ],
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    super.key,
    required this.icon,
    required this.label,
    required this.spoken,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String spoken;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: spoken,
      excludeSemantics: true,
      onTap: onTap,
      child: AppCard(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppTokens.spaceMedium,
          vertical: AppTokens.spaceMedium,
        ),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppTokens.playButton),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: AppTokens.iconMedium * 1.5,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: AppTokens.spaceSmall),
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
