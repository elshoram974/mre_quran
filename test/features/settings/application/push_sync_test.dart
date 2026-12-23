import 'dart:async';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/push/push_providers.dart';
import 'package:mre_quran/features/settings/application/push_sync_provider.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';

import '../../../helpers/fake_push.dart';
import '../../../helpers/memory_settings_repository.dart';

void main() {
  testWidgets('follows the switch and the language, and each return', (
    tester,
  ) async {
    final push = FakePush();
    final container = ProviderContainer(
      overrides: [
        pushPlatformProvider.overrideWithValue(push),
        pushRecordStoreProvider.overrideWithValue(MemoryPushRecordStore()),
        pushDebugBuildProvider.overrideWithValue(false),
        // The default scheduler says notifications are allowed.
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository()..settings = const AppSettings(),
        ),
      ],
    );
    addTearDown(container.dispose);
    Future<void> settle() async {
      await tester.pump();
      await tester.pump();
    }

    await container.read(settingsProvider.future);
    container.listen(pushSyncProvider, (_, _) {});
    await settle();
    expect(push.take(), ['+all', '+lang_ar']);

    final notifier = container.read(settingsProvider.notifier);
    await notifier.save(const AppSettings(localeCode: 'en'));
    await settle();
    expect(push.take(), ['+lang_en', '-lang_ar']);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle();
    expect(push.take(), isEmpty);

    await notifier.save(
      const AppSettings(localeCode: 'en', announcementsEnabled: false),
    );
    await settle();
    expect(push.take(), ['-all', '-lang_en', 'stop']);
  });

  testWidgets('a slow answer does not bring back a switch turned off', (
    tester,
  ) async {
    final push = FakePush();
    final scheduler = _SlowScheduler();
    final container = ProviderContainer(
      overrides: [
        pushPlatformProvider.overrideWithValue(push),
        pushRecordStoreProvider.overrideWithValue(MemoryPushRecordStore()),
        pushDebugBuildProvider.overrideWithValue(false),
        reminderSchedulerProvider.overrideWithValue(scheduler),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository()..settings = const AppSettings(),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(settingsProvider.future);
    container.listen(pushSyncProvider, (_, _) {});
    await tester.pump();
    await container
        .read(settingsProvider.notifier)
        .save(const AppSettings(announcementsEnabled: false));
    await tester.pump();
    // The switch's own call is answered first, the older one last.
    for (final answer in scheduler.asked.reversed) {
      answer.complete(true);
      await tester.pump();
    }
    await tester.pump();
    expect(push.take(), isEmpty);
  });
}

class _SlowScheduler extends Fake implements ReminderScheduler {
  final asked = <Completer<bool>>[];

  @override
  Future<bool> isAllowed() {
    asked.add(Completer<bool>());
    return asked.last.future;
  }
}
