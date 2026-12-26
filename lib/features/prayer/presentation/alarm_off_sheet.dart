import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_group_card.dart';
import '../../../core/widgets/app_sheet.dart';

/// How an alarm is switched off.
enum AlarmOff {
  /// Its next ring only.
  once,

  /// Until the person switches it on again.
  always,
}

/// Asks how to switch an alarm off, as an alarm clock does: only the ring due
/// at [next] (words for its day and time), or altogether. Null when the sheet
/// is closed, and the alarm stays as it was.
Future<AlarmOff?> showAlarmOffSheet(
  BuildContext context, {
  required String next,
}) => AppSheet.show<AlarmOff>(
  context: context,
  builder: (context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    Widget choice(AlarmOff off, IconData icon, String title, String hint) =>
        ListTile(
          key: ValueKey(off),
          leading: Icon(icon, color: theme.colorScheme.primary),
          title: Text(title),
          subtitle: Text(hint),
          onTap: () => Navigator.of(context).pop(off),
        );
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(AppTokens.spaceMedium),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.alarmStopTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          AppGroupCard(
            children: [
              choice(
                AlarmOff.once,
                Icons.skip_next_rounded,
                l10n.alarmStopOnce,
                l10n.alarmStopOnceHint(next),
              ),
              choice(
                AlarmOff.always,
                Icons.alarm_off_rounded,
                l10n.alarmStopAlways,
                l10n.alarmStopAlwaysHint,
              ),
            ],
          ),
        ],
      ),
    );
  },
);
