import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_notice.dart';
import '../../permissions/domain/app_permission.dart';
import '../../permissions/presentation/permission_how_button.dart';
import '../../prayer/application/prayer_provider.dart';
import '../application/adhan_providers.dart';

/// Says, in red, that battery saving can stop the adhan, the prayer's alerts
/// and the prayer alarms, while any of them is on and the phone restricts the app's battery
/// use; with a button to the app's settings, where the person makes it
/// unrestricted, and on a phone whose maker has its own autostart page
/// (Huawei, Xiaomi…), a button to that too. It looks again each time the app
/// comes back, so it goes once that is done.
///
/// With [autostartTip], a phone with such a page is reminded of it even
/// when unrestricted, in a quiet notice: no app can read that setting.
class AdhanBatteryNotice extends ConsumerStatefulWidget {
  /// Creates the notice.
  const AdhanBatteryNotice({
    super.key,
    this.autostartTip = false,
    this.forAlarms = false,
  });

  /// Whether a prayer alarm is on, which battery saving can hold back as
  /// well: the notice shows for that too.
  final bool forAlarms;

  /// Whether the quiet reminder of the maker's autostart page shows.
  final bool autostartTip;

  @override
  ConsumerState<AdhanBatteryNotice> createState() => _AdhanBatteryNoticeState();
}

class _AdhanBatteryNoticeState extends ConsumerState<AdhanBatteryNotice> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(adhanBatteryUnrestrictedProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final playing =
        ref.watch(adhanSupportedProvider).value == true &&
        (ref.watch(adhanSettingsProvider).value?.playAdhan ?? false);
    final alerting = ref.watch(
      prayerProvider.select(
        (state) => state.value?.settings.needsSchedule ?? false,
      ),
    );
    if (!playing && !alerting && !widget.forAlarms) {
      return const SizedBox.shrink();
    }
    final unrestricted =
        ref.watch(adhanBatteryUnrestrictedProvider).value ?? true;
    final autostart = ref.watch(adhanAutostartProvider).value ?? false;
    final l10n = context.l10n;
    final platform = ref.read(adhanPlatformProvider);
    final autostartButton = OutlinedButton(
      onPressed: platform.openAutostartSettings,
      child: Text(l10n.adhanAutostartAction),
    );
    final autostartNote = widget.forAlarms
        ? l10n.alarmsAutostartNote
        : l10n.adhanAutostartNote;
    if (unrestricted) {
      if (!autostart || !widget.autostartTip) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsetsDirectional.only(top: AppTokens.spaceSmall),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNotice(autostartNote, icon: Icons.restart_alt),
            const SizedBox(height: AppTokens.spaceSmall),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: autostartButton,
            ),
          ],
        ),
      );
    }
    // On the alarms' own page it is the alarms it speaks of.
    final note = widget.forAlarms
        ? l10n.alarmsBatteryNote
        : l10n.adhanBatteryNote;
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AppTokens.spaceSmall),
      child: AppNotice(
        autostart ? '$note\n$autostartNote' : note,
        important: true,
        icon: Icons.battery_alert_outlined,
        action: Wrap(
          spacing: AppTokens.spaceSmall,
          runSpacing: AppTokens.spaceSmall,
          children: [
            FilledButton(
              onPressed: platform.openAppSettings,
              child: Text(l10n.adhanBatteryAction),
            ),
            if (autostart) autostartButton,
            const PermissionHowButton(AppPermission.battery),
          ],
        ),
      ),
    );
  }
}
