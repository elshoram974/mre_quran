import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_art_tile.dart';
import '../application/last_played_provider.dart';
import '../application/recitation_controller.dart';
import 'listen_art.dart';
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
            child: AppArtTile(
              key: const ValueKey('modeCar'),
              asset: ListenPicture.car.asset,
              draw: ListenPicture.car.draw,
              disc: ArtDisc.dhikr,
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
            child: AppArtTile(
              key: const ValueKey('modeSleep'),
              asset: ListenPicture.sleep.asset,
              draw: ListenPicture.sleep.draw,
              disc: ArtDisc.dhikr,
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
