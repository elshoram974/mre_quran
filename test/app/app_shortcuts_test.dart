import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/app_shortcuts.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/app/shortcut_usage.dart';
import 'package:mre_quran/core/features/app_feature.dart';
import 'package:mre_quran/core/features/features_provider.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';
import 'package:quick_actions/quick_actions.dart';

/// Records what the app offers, and lets a test tap a shortcut.
class _FakeQuickActions implements QuickActions {
  QuickActionHandler? handler;
  List<ShortcutItem> items = [];

  @override
  Future<void> initialize(QuickActionHandler handler) async =>
      this.handler = handler;

  @override
  Future<void> setShortcutItems(List<ShortcutItem> items) async =>
      this.items = items;

  @override
  Future<void> clearShortcutItems() async => items = [];
}

/// The shortcuts' order, kept in memory.
class _MemoryUsage implements ShortcutUsageRepository {
  _MemoryUsage([this.names = const []]);

  List<String> names;

  @override
  Future<List<String>> load() async => names;

  @override
  Future<void> save(List<String> names) async => this.names = names;
}

void main() {
  Future<(_FakeQuickActions, GoRouter)> pump(
    WidgetTester tester, {
    Locale locale = const Locale('ar'),
    _MemoryUsage? usage,
    Features features = Features.all,
  }) async {
    final quick = _FakeQuickActions();
    final router = GoRouter(
      initialLocation: AppRoute.settings.path,
      routes: [
        for (final path in [
          AppRoute.settings.path,
          AppRoute.tools.path,
          for (final shortcut in AppShortcut.values) shortcut.route.path,
          AppRoute.listenCar.path,
          AppRoute.adhkarSession.path,
        ])
          GoRoute(path: path, builder: (_, _) => Text(path)),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          quickActionsProvider.overrideWithValue(quick),
          routerProvider.overrideWithValue(router),
          shortcutUsageRepositoryProvider.overrideWithValue(
            usage ?? _MemoryUsage(),
          ),
          initialFeaturesProvider.overrideWithValue(features),
        ],
        child: MaterialApp.router(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          routerConfig: router,
          builder: (_, child) => AppShortcutsScope(child: child!),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (quick, router);
  }

  List<String> types(_FakeQuickActions quick) => [
    for (final item in quick.items) item.type,
  ];

  Future<void> push(WidgetTester tester, GoRouter router, String path) async {
    unawaited(router.push<void>(path));
    await tester.pumpAndSettle();
  }

  testWidgets('offers four before anything was used, named in the app '
      'language, each with its icon', (tester) async {
    final (quick, _) = await pump(tester);
    expect(types(quick), ['prayerTimes', 'adhkar', 'qibla', 'reader']);
    expect(quick.items.map((item) => item.localizedTitle), [
      'مواقيت الصلاة والأذان',
      'الأذكار',
      'القبلة',
      'متابعة القراءة',
    ]);
    expect(
      quick.items.every((item) => item.icon!.startsWith('ic_shortcut_')),
      isTrue,
    );
  });

  testWidgets('names them in English when the app is in English', (
    tester,
  ) async {
    final (quick, _) = await pump(tester, locale: const Locale('en'));
    expect(quick.items.first.localizedTitle, 'Prayer times and adhan');
  });

  testWidgets('a feature gone into goes first and pushes the others down, '
      'and is kept', (tester) async {
    final usage = _MemoryUsage();
    final (quick, router) = await pump(tester, usage: usage);

    await push(tester, router, AppRoute.teaching.path);
    expect(types(quick), ['teaching', 'prayerTimes', 'adhkar', 'qibla']);

    router.go(AppRoute.listen.path);
    await tester.pumpAndSettle();
    expect(types(quick), ['listen', 'teaching', 'prayerTimes', 'adhkar']);
    expect(usage.names, ['listen', 'teaching']);
  });

  testWidgets('going back to a page is not a use of it', (tester) async {
    final (quick, router) = await pump(tester);
    await push(tester, router, AppRoute.qibla.path);
    await push(tester, router, AppRoute.mosques.path);
    router.pop();
    await tester.pumpAndSettle();
    expect(types(quick).take(2), ['mosques', 'qibla']);
  });

  testWidgets('a list of adhkar counts for the adhkar, or for the duas it '
      'was opened from', (tester) async {
    final (quick, router) = await pump(tester);
    await push(tester, router, AppRoute.adhkarSessionPath('morning'));
    expect(types(quick).first, 'adhkar');

    await push(tester, router, AppRoute.toolsDuas.path);
    await push(tester, router, AppRoute.adhkarSessionPath('quran'));
    expect(types(quick).first, 'duas');
  });

  testWidgets('the car player under Listen is not the Listen tab', (
    tester,
  ) async {
    final usage = _MemoryUsage();
    final (_, router) = await pump(tester, usage: usage);
    await push(tester, router, AppRoute.listenCar.path);
    expect(usage.names, isEmpty);
  });

  testWidgets('starts from the order kept by the last run, without what is '
      'no longer a shortcut', (tester) async {
    final (quick, _) = await pump(
      tester,
      usage: _MemoryUsage(['search', 'gone', 'duas']),
    );
    expect(types(quick), ['search', 'duas', 'prayerTimes', 'adhkar']);
  });

  testWidgets('a feature turned off is not offered, however lately used', (
    tester,
  ) async {
    final (quick, _) = await pump(
      tester,
      usage: _MemoryUsage(['teaching']),
      features: const Features({AppFeature.appShortcuts, AppFeature.duas}),
    );
    expect(types(quick), ['reader', 'duas']);
  });

  testWidgets('offers none while the shortcuts are turned off', (tester) async {
    final (quick, _) = await pump(
      tester,
      features: const Features({AppFeature.duas}),
    );
    expect(quick.items, isEmpty);
  });

  testWidgets('a tapped shortcut opens its screen', (tester) async {
    final (quick, _) = await pump(tester);
    for (final shortcut in AppShortcut.values) {
      quick.handler!(shortcut.name);
      await tester.pumpAndSettle();
      expect(
        find.text(shortcut.route.path),
        findsOneWidget,
        reason: shortcut.name,
      );
    }
    // Something that is not one of ours does nothing.
    final last = AppShortcut.values.last.route.path;
    quick.handler!('other');
    await tester.pumpAndSettle();
    expect(find.text(last), findsOneWidget);
  });

  test('every shortcut has its icon on both platforms', () {
    for (final shortcut in AppShortcut.values) {
      for (final density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
        expect(
          File(
            'android/app/src/main/res/drawable-$density/${shortcut.icon}.png',
          ).existsSync(),
          isTrue,
          reason: '${shortcut.icon} $density',
        );
      }
      expect(
        File(
          'ios/Runner/Assets.xcassets/${shortcut.icon}.imageset/Contents.json',
        ).existsSync(),
        isTrue,
        reason: shortcut.icon,
      );
    }
  });
}
