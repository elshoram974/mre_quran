import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_times_page.dart';

import '../../helpers/prayer_pages.dart';

const _note =
    'قد يؤخّر أندرويد التنبيه، وقد يطول التأخير، ما لم يُسمح بالمنبّهات الدقيقة.';

void main() {
  testWidgets('exact alarms allowed in the system settings are seen when the '
      'app comes back, and the alerts are planned again', (tester) async {
    final harness = await pumpPrayerPage(
      tester,
      home: const Scaffold(body: PrayerTimesPage()),
      place: PrayerPlace(30.04, 31.24),
      settings: const PrayerSettings(
        alerts: {DailyPrayer.dhuhr},
        automaticLocation: false,
      ),
      exact: false,
    );
    await revealOnPage(tester, find.text(_note));
    expect(find.text(_note), findsOneWidget);

    // Allowed in the system settings, away from the app.
    harness.scheduler.exactAllowed = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text(_note), findsNothing);
    expect(harness.repository.settings.alerts, {DailyPrayer.dhuhr});
  });
}
