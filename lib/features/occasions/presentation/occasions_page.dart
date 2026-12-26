import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/ticking_clock.dart';
import '../../../core/widgets/app_group_card.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/app_switch_tile.dart';
import '../../adhkar/application/reminders_provider.dart';
import '../../prayer/application/prayer_provider.dart';
import '../../prayer/domain/hijri_date.dart';
import '../../prayer/presentation/prayer_labels.dart';
import '../../settings/application/digits_provider.dart';
import '../application/occasion_text.dart';
import '../application/occasions_provider.dart';
import '../domain/occasions.dart';

/// The occasions to come, soonest first: how far each is, and whether to be
/// reminded of it the evening before.
class OccasionsPage extends ConsumerWidget {
  /// Creates the page.
  const OccasionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final today = ref.watch(
      tickingNowProvider.select(
        (now) => DateTime(now.year, now.month, now.day),
      ),
    );
    final shift = ref.watch(hijriShiftProvider);
    final off = ref.watch(occasionRemindersProvider).value;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final dates = OccasionPlan.next(
      today: today,
      hijriOf: (day) => HijriDate.of(day, shift: shift),
    );

    Future<void> remind(Occasion occasion, bool on) async {
      final result = await ref
          .read(occasionRemindersProvider.notifier)
          .setReminder(occasion, on);
      if (result == ReminderToggleResult.permissionDenied && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(AppSnackBar(l10n.adhkarPermissionDenied));
      }
    }

    String when(DateTime day) {
      final days = DateTime.utc(
        day.year,
        day.month,
        day.day,
      ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
      final date = hijriLabel(l10n, HijriDate.of(day, shift: shift), digits);
      return '$date\n${l10n.occasionIn(days, digits('$days'))}';
    }

    return AppPageScaffold(
      title: l10n.occasionsTitle,
      body: ContentContainer(
        maxWidth: AppTokens.readingMaxWidth,
        child: ListView(
          padding: pagePadding(context),
          children: [
            AppGroupCard(
              children: [
                for (final date in dates)
                  if (date.occasion.reminds)
                    AppSwitchTile(
                      key: ValueKey(date.occasion),
                      value: off != null && !off.contains(date.occasion),
                      onChanged: off == null
                          ? null
                          : (on) => remind(date.occasion, on),
                      title: OccasionText.name(l10n, date.occasion),
                      subtitle: when(date.day),
                    )
                  else
                    ListTile(
                      key: ValueKey(date.occasion),
                      title: Text(OccasionText.name(l10n, date.occasion)),
                      subtitle: Text(when(date.day)),
                    ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMedium),
            Text(
              l10n.occasionsNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: AppTokens.evidenceLineHeight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
