import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/app_brand.dart';
import 'package:mre_quran/core/widgets/app_dialog.dart';
import 'package:mre_quran/core/widgets/app_prompt.dart';
import 'package:mre_quran/core/widgets/app_sheet.dart';
import 'package:mre_quran/core/widgets/app_sheet_title.dart';
import 'package:mre_quran/core/widgets/app_star.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

const _long =
    'يحتاج التطبيق إلى هذا الإذن ليصلك التنبيه في وقته، وبدونه قد يتأخر '
    'أو لا يأتي أبدًا، ويمكنك تغييره متى شئت من الإعدادات.';

Future<void> _pump(
  WidgetTester tester,
  Widget Function(BuildContext) body, {
  String locale = 'ar',
  ThemeData? theme,
  double textScale = 1,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light,
      locale: Locale(locale),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(body: Builder(builder: body)),
    ),
  );
}

Widget _opener(BuildContext context, {int? Function()? result}) => TextButton(
  onPressed: () => AppDialog.show<void>(
    context: context,
    builder: (context) => AppPrompt(
      icon: Icons.notifications_off_outlined,
      tone: AppTone.caution,
      title: 'الإشعارات مغلقة',
      message: _long,
      points: const ['لن يصلك أذان الصلاة', 'ولا تذكيرات الأذكار'],
      emphasis: 'افتح الإذن من الإعدادات',
      primary: AppPromptAction('فتح الإعدادات', () {}),
      secondary: AppPromptAction('لا أعرف كيف', () {}),
      tertiary: AppPromptAction('لاحقًا', () => Navigator.of(context).pop()),
    ),
  ),
  child: const Text('open'),
);

void main() {
  for (final (name, theme, locale, size, scale) in [
    ('compact Arabic', AppTheme.light, 'ar', const Size(320, 568), 2.0),
    ('compact English dark', AppTheme.dark, 'en', const Size(360, 640), 1.0),
    ('medium dark', AppTheme.dark, 'ar', const Size(700, 1000), 1.3),
    ('expanded', AppTheme.light, 'en', const Size(1280, 800), 1.0),
    (
      'iOS compact large text',
      AppTheme.light.copyWith(platform: TargetPlatform.iOS),
      'ar',
      const Size(320, 568),
      2.0,
    ),
    (
      'iOS expanded dark',
      AppTheme.dark.copyWith(platform: TargetPlatform.iOS),
      'en',
      const Size(1024, 768),
      1.0,
    ),
  ]) {
    testWidgets('a dialog fits $name and keeps every part', (tester) async {
      await _pump(
        tester,
        _opener,
        theme: theme,
        locale: locale,
        size: size,
        textScale: scale,
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(AppBrand), findsOneWidget);
      expect(find.byType(AppStarMedallion), findsOneWidget);
      expect(find.text('الإشعارات مغلقة'), findsOneWidget);
      expect(find.text('لن يصلك أذان الصلاة'), findsOneWidget);
      expect(find.byType(FilledButton), findsOneWidget);
      expect(find.byType(OutlinedButton), findsOneWidget);
      final panel = tester.getSize(find.byType(AppDialogPanel));
      expect(panel.width, lessThanOrEqualTo(420));
      expect(
        find.ancestor(
          of: find.byType(AppDialogPanel),
          matching: find.byType(GlassContainer),
        ),
        theme.platform == TargetPlatform.iOS ? findsOneWidget : findsNothing,
      );
      // What does not fit scrolls, so the way out is always reachable.
      await tester.ensureVisible(find.text('لاحقًا'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('لاحقًا'));
      await tester.pumpAndSettle();
      expect(find.byType(AppDialogPanel), findsNothing);
    });
  }

  testWidgets('a tap outside closes a Material dialog, not the iOS one', (
    tester,
  ) async {
    for (final (platform, closes) in [
      (TargetPlatform.android, true),
      (TargetPlatform.iOS, false),
    ]) {
      await _pump(
        tester,
        _opener,
        theme: AppTheme.light.copyWith(platform: platform),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(
        find.byType(AppDialogPanel),
        closes ? findsNothing : findsOneWidget,
        reason: '$platform',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('an action that cannot be done yet is off', (tester) async {
    await _pump(
      tester,
      (_) => const SingleChildScrollView(
        child: AppPrompt(
          title: 't',
          primary: AppPromptAction('حذف', null, destructive: true),
        ),
      ),
    );
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('a sheet title with buttons at its end fits large text', (
    tester,
  ) async {
    await _pump(
      tester,
      (context) => TextButton(
        onPressed: () => AppSheet.show<void>(
          context: context,
          builder: (_) => Padding(
            padding: const EdgeInsets.all(16),
            child: AppSheetTitle(
              'أسباب النزول',
              subtitle: 'سورة البقرة، الآية ٢٥٥',
              icon: Icons.history_edu_outlined,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ),
          ),
        ),
        child: const Text('open'),
      ),
      textScale: 2,
      size: const Size(320, 640),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(AppCrowned), findsOneWidget);
    expect(find.text('أسباب النزول'), findsOneWidget);
  });

  testWidgets('a title beside other things in a Wrap takes only its room', (
    tester,
  ) async {
    await _pump(
      tester,
      (_) => Wrap(
        children: [
          const AppSheetTitle('أذكار الصباح'),
          TextButton(onPressed: () {}, child: const Text('القائمة')),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(AppSheetTitle)).width, lessThan(390));
  });
}
