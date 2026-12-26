import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/occasions/presentation/occasions_page.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../helpers/adhkar_app.dart';

void main() {
  for (final (name, locale, size, scale, theme, words) in [
    ('Arabic compact', 'ar', const Size(320, 640), 1.0, null, 'أول رمضان'),
    ('English dark, large text', 'en', const Size(390, 844), 2.0, true, ''),
    ('expanded', 'en', const Size(1200, 800), 1.0, null, 'First of Ramadan'),
  ]) {
    testWidgets('the occasions fit: $name', (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      await pumpAdhkarApp(
        tester,
        at: '/tools/occasions',
        locale: locale,
        size: size,
        textScale: scale,
        theme: theme == null ? null : AppTheme.dark,
        now: DateTime(2026, 12, 25, 10),
      );
      await tester.pumpAndSettle();
      expect(find.byType(OccasionsPage), findsOneWidget);
      if (words.isNotEmpty) expect(find.text(words), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
