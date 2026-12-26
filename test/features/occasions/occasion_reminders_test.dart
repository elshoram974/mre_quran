import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/occasions/application/occasions_provider.dart';
import 'package:mre_quran/features/occasions/domain/occasions.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/memory_settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the reminding occasions are planned, and only they', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final scheduler = FakeReminderScheduler();
    final container = ProviderContainer(
      overrides: [
        reminderSchedulerProvider.overrideWithValue(scheduler),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 25, 10)),
      ],
    );
    addTearDown(container.dispose);
    final notifier = container.read(occasionRemindersProvider.notifier);
    await notifier.reschedule();

    Future<Set<int>> pending() async =>
        (await scheduler.pendingIds()).where(OccasionPlan.owns).toSet();
    final all = {
      for (final occasion in Occasion.values)
        if (occasion.reminds) OccasionPlan.idOf(occasion),
    };
    expect(all, hasLength(6));
    expect(await pending(), all);

    await notifier.setReminder(Occasion.ramadan, false);
    expect(
      await pending(),
      all.difference({OccasionPlan.idOf(Occasion.ramadan)}),
    );
  });
}
