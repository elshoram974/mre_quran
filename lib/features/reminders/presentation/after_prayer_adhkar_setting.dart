import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../prayer/application/prayer_provider.dart' show prayerNameOn;
import '../../prayer/domain/prayer_alerts.dart';
import '../../prayer/domain/prayer_times.dart';

/// The delay of the after-prayer adhkar reminder: smart by default (after the
/// iqama and the prayer, with the minutes each prayer gets), or a number of
/// minutes after the adhan the person chooses (D-126).
class AfterPrayerAdhkarSetting extends StatelessWidget {
  /// Creates the setting for [settings], whose own delay is [afterMinutes]
  /// (null: the smart default). [digits] writes a number in the app's digits.
  const AfterPrayerAdhkarSetting({
    super.key,
    required this.afterMinutes,
    required this.settings,
    required this.digits,
    required this.onChanged,
    this.today,
  });

  /// The person's own delay, or null for the smart default.
  final int? afterMinutes;

  /// The prayer settings, for the iqama the estimate counts.
  final PrayerSettings settings;

  /// Writes a number in the digits the person chose.
  final String Function(int) digits;

  /// Called with the minutes chosen, or null for the smart default.
  final ValueChanged<int?> onChanged;

  /// The day the minutes shown are for (Friday's Dhuhr differs); now when null.
  final DateTime? today;

  // The select holds non-null values: zero stands for the smart default.
  static const int _auto = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final day = today ?? DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSelectField<int>(
          label: l10n.adhkarPrayerAfter,
          value: afterMinutes ?? _auto,
          options: [
            AppSelectOption(value: _auto, label: l10n.adhkarPrayerAfterAuto),
            for (final minutes in PrayerSettings.choices)
              AppSelectOption(
                value: minutes,
                label: l10n.adhkarPrayerMinutes(digits(minutes)),
              ),
          ],
          onChanged: (value) => onChanged(value == _auto ? null : value),
        ),
        const SizedBox(height: 8),
        if (afterMinutes == null) ...[
          Text(
            l10n.adhkarPrayerAfterAutoHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          for (final prayer in DailyPrayer.values)
            Padding(
              padding: const EdgeInsetsDirectional.only(top: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(prayerNameOn(l10n, prayer, day))),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      l10n.adhkarPrayerAfterAutoRow(
                        digits(settings.afterMinutesFor(prayer, day)),
                      ),
                      textAlign: TextAlign.end,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
