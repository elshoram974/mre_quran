import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
