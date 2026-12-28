import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/time/ticking_clock.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../settings/application/digits_provider.dart';
import '../application/prayer_provider.dart';
import '../domain/awaited_moment.dart';
import 'prayer_labels.dart';

/// A card that shows the next prayer and opens the prayer times.
class PrayerTimesCard extends ConsumerWidget {
  /// Creates the card.
  const PrayerTimesCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final formatDisplayDigits = ref.watch(displayDigitsFormatterProvider);
    final now = ref.watch(tickingNowProvider);
    // The same moment the reader's pill counts down to.
    final awaited = ref.watch(awaitedMomentProvider);
    final String subtitle;
    if (awaited == null) {
      subtitle = l10n.prayerNoPlaceTitle;
    } else {
      final name = prayerNameOn(l10n, awaited.prayer, awaited.day);
      final left = formatUntil(l10n, awaited.at.difference(now), digits);
      String timed(String what) =>
          '$what · '
          '${formatPrayerTime(context, awaited.at, formatDisplayDigits)} · '
          '${l10n.prayerIn(left)}';
      subtitle = switch (awaited.kind) {
        AwaitedKind.iqama => l10n.iqamaCardSubtitle(name, left),
        AwaitedKind.sunrise => timed(l10n.prayerSunrise),
        AwaitedKind.prayer => timed(name),
      };
    }
    return AppTileCard(
      icon: Icons.access_time_rounded,
      title: l10n.prayerTimesTitle,
      subtitle: subtitle,
      onTap: () => context.go(AppRoute.prayerTimes.path),
    );
  }
}
