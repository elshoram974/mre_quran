import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/notifications/reminder_scheduler_provider.dart';
import '../../../core/push/push_providers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../privacy/application/privacy_providers.dart';
import 'settings_provider.dart';

/// Joins and leaves the announcements' topics as the switch, the language and
/// the phone's notification permission change: after the first frame, on a
/// change of the settings, and on each return to the app (where a permission
/// just given or taken is seen). It never asks for the permission.
final pushSyncProvider = Provider<void>((ref) {
  Future<void> sync() async {
    if (ref.read(settingsProvider).value == null) return;
    try {
      // Nothing more is read on a phone that cannot receive.
      if (!await ref.read(pushPlatformProvider).available()) return;
      if (!ref.mounted) return;
      final allowed = await ref.read(reminderSchedulerProvider).isAllowed();
      if (!ref.mounted) return;
      // Where agreement comes first, this app's policy is agreed to before
      // anything is joined under it.
      final agreed =
          (await ref.read(consentRepositoryProvider).load()).accepted;
      if (!ref.mounted) return;
      final unagreed =
          agreed != null && agreed < AppConfig.privacyPolicyVersion;
      // Read after the waiting: an older call that ends last must not bring
      // back a switch since turned off.
      final settings = ref.read(settingsProvider).value;
      if (settings == null) return;
      await ref
          .read(pushReconcilerProvider)
          .reconcile(
            wanted: settings.announcementsEnabled && !unagreed,
            allowed: allowed,
            language: settings.localeCode,
            channelName: lookupAppLocalizations(Locale(settings.localeCode))
                .pushChannelName,
          );
    } on Object catch (error) {
      AppLogger.debug('Push not synced: ${error.runtimeType}');
    }
  }

  ref.listen(
    settingsProvider.select(
      (value) => (value.value?.announcementsEnabled, value.value?.localeCode),
    ),
    (_, _) => unawaited(sync()),
  );
  // The updated policy was agreed to.
  ref.listen(pendingPolicyProvider, (before, after) {
    if (before != null && after == null) unawaited(sync());
  });
  final returns = AppLifecycleListener(onResume: () => unawaited(sync()));
  ref.onDispose(returns.dispose);
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (ref.mounted) unawaited(sync());
  });
  WidgetsBinding.instance.ensureVisualUpdate();
});
