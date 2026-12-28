import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/config/app_version.dart';
import 'package:mre_quran/core/config/store_links.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/links/link_opener.dart';
import 'package:mre_quran/core/remote_config/remote_values.dart';
import 'package:mre_quran/core/remote_config/remote_values_provider.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/app_update/presentation/update_gate.dart';
import 'package:mre_quran/features/startup/application/startup_providers.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

/// Hands over [values] as Remote Config would, once started.
class _Source implements RemoteConfigSource {
  _Source(this.values);

  final RemoteValues values;

  @override
  Future<void> start(void Function(RemoteValues values) onValues) async =>
      onValues(values);
}

/// Hands over what the test publishes, as the realtime listener does.
class _Live implements RemoteConfigSource {
  late void Function(RemoteValues values) publish;

  @override
  Future<void> start(void Function(RemoteValues values) onValues) async =>
      publish = onValues;
}

class _Links implements LinkOpener {
  _Links({this.works = true});

  final bool works;
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return works;
  }
}

RemoteValues _rules(Map<String, Object> google, {String? playLink}) =>
    RemoteValues.read(
      (key) => switch (key) {
        RemoteValues.updateConfigKey => jsonEncode({'google': google}),
        'play_store_link' => playLink ?? '',
        _ => '',
      },
    );

ProviderContainer _container(RemoteValues values) {
  final container = ProviderContainer(
    overrides: [
      remoteConfigSourceProvider.overrideWithValue(_Source(values)),
      appVersionProvider.overrideWith(
        (ref) async => (version: '1.0.0', build: '3'),
      ),
      appStoreProvider.overrideWith((ref) async => AppStore.google),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<UpdateNeed> _need(ProviderContainer container) async {
  container.listen(updateNeedProvider, (_, _) {});
  await container.read(appVersionProvider.future);
  await container.read(appStoreProvider.future);
  await pumpEventQueue();
  return container.read(updateNeedProvider);
}

void main() {
  test('nothing is asked until the rules arrive, nor by rules that ask '
      'nothing of this build', () async {
    expect(await _need(_container(const RemoteValues())), UpdateNeed.none);
    expect(
      await _need(_container(_rules({'min_build': 2, 'current_version': 3}))),
      UpdateNeed.none,
    );
  });

  // As published: the newest and the lowest allowed are both build 9.
  test('a rule whose lowest and newest builds are one asks the builds below '
      'it to update, and nothing of it', () {
    const rule = UpdateRule(minBuild: 9, currentBuild: 9, showUpdate: true);
    expect(rule.needOf(8), UpdateNeed.required);
    expect(rule.needOf(9), UpdateNeed.none);
    expect(rule.needOf(10), UpdateNeed.none);
  });

  test('the store\'s rule decides: required below its lowest build, offered '
      'below its newest', () async {
    expect(
      await _need(_container(_rules({'min_build': 4}))),
      UpdateNeed.required,
    );
    expect(
      await _need(
        _container(_rules({'current_version': 5, 'show_update': true})),
      ),
      UpdateNeed.optional,
    );
  });

  for (final locale in ['ar', 'en']) {
    testWidgets('a required update covers the app and leads to the store '
        '($locale, dark)', (tester) async {
      final links = _Links();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            remoteConfigSourceProvider.overrideWithValue(
              _Source(
                _rules({
                  'min_build': 9,
                }, playLink: 'https://play.google.com/store/apps/details?id=a'),
              ),
            ),
            appVersionProvider.overrideWith(
              (ref) async => (version: '1.0.0', build: '3'),
            ),
            appStoreProvider.overrideWith((ref) async => AppStore.google),
            linkOpenerProvider.overrideWithValue(links),
          ],
          child: MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.dark,
            home: const UpdateGate(child: Scaffold(body: Text('the app'))),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l10n = lookupAppLocalizations(Locale(locale));
      expect(find.text(l10n.updateRequiredTitle), findsOneWidget);
      await tester.tap(find.text(l10n.updateNow));
      await tester.pumpAndSettle();
      expect(links.opened, [
        Uri.parse('https://play.google.com/store/apps/details?id=a'),
      ]);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('when the store cannot be opened, the screen says how to update, '
      'and the button stays to try again', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          remoteConfigSourceProvider.overrideWithValue(
            _Source(_rules({'min_build': 9})),
          ),
          appVersionProvider.overrideWith(
            (ref) async => (version: '1.0.0', build: '3'),
          ),
          appStoreProvider.overrideWith((ref) async => AppStore.google),
          linkOpenerProvider.overrideWithValue(_Links(works: false)),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: UpdateGate(child: Scaffold(body: Text('the app'))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final l10n = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.text(l10n.updateNow));
    await tester.pumpAndSettle();
    expect(find.text(l10n.updateRequiredByHand(l10n.appTitle)), findsOneWidget);
    expect(find.text(l10n.updateNow), findsOneWidget);
  });

  testWidgets('the offer comes over a page that is open, and a required update '
      'holds the back button', (tester) async {
    final source = _Live();
    final navigator = GlobalKey<NavigatorState>();
    final router = GoRouter(
      navigatorKey: navigator,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('first')),
          routes: [
            GoRoute(
              path: 'open',
              builder: (_, _) => const Scaffold(body: Text('second')),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          remoteConfigSourceProvider.overrideWithValue(source),
          appVersionProvider.overrideWith(
            (ref) async => (version: '1.0.0', build: '9'),
          ),
          appStoreProvider.overrideWith((ref) async => AppStore.google),
          routerProvider.overrideWithValue(router),
          startupReadyProvider.overrideWithValue(true),
        ],
        child: MaterialApp.router(
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => UpdateGate(child: child!),
        ),
      ),
    );
    router.go('/open');
    await tester.pumpAndSettle();
    final l10n = lookupAppLocalizations(const Locale('en'));

    source.publish(_rules({'current_version': 10, 'show_update': true}));
    await tester.pumpAndSettle();
    expect(find.text(l10n.updateAvailableTitle), findsOneWidget);

    // Required while the offer is still up: it covers that too.
    source.publish(_rules({'min_build': 10}));
    await tester.pumpAndSettle();
    expect(find.text(l10n.updateRequiredTitle), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/open');
    expect(find.text(l10n.updateRequiredTitle), findsOneWidget);
  });

  testWidgets('a required update with no store address says how, with no '
      'button that would do nothing', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          remoteConfigSourceProvider.overrideWithValue(
            _Source(_rules({'min_build': 9})),
          ),
          appVersionProvider.overrideWith(
            (ref) async => (version: '1.0.0', build: '3'),
          ),
          appStoreProvider.overrideWith((ref) async => AppStore.google),
          storeUrlProvider.overrideWith((ref, store) => ''),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: UpdateGate(child: Scaffold(body: Text('the app'))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(find.text(l10n.updateRequiredByHand(l10n.appTitle)), findsOneWidget);
    expect(find.text(l10n.updateNow), findsNothing);
  });

  testWidgets('rules published while the app is open are followed at once: '
      'each newer build is offered once, and the app keeps its place', (
    tester,
  ) async {
    final source = _Live();
    final navigator = GlobalKey<NavigatorState>();
    final router = GoRouter(
      navigatorKey: navigator,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: _Counter()),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          remoteConfigSourceProvider.overrideWithValue(source),
          appVersionProvider.overrideWith(
            (ref) async => (version: '1.0.0', build: '9'),
          ),
          appStoreProvider.overrideWith((ref) async => AppStore.google),
          routerProvider.overrideWithValue(router),
          startupReadyProvider.overrideWithValue(true),
        ],
        child: MaterialApp.router(
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => UpdateGate(child: child!),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final l10n = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.text('0'));
    await tester.pump();

    Future<void> publish(int newest, {int lowest = 0}) async {
      source.publish(
        _rules({
          'min_build': lowest,
          'current_version': newest,
          'show_update': true,
        }),
      );
      await tester.pumpAndSettle();
    }

    await publish(9);
    expect(find.text(l10n.updateAvailableTitle), findsNothing);
    for (final newest in [10, 11]) {
      await publish(newest);
      expect(find.text(l10n.updateAvailableTitle), findsOneWidget);
      // Updating is what the sheet offers: the main button.
      expect(find.widgetWithText(FilledButton, l10n.updateNow), findsOneWidget);
      expect(find.widgetWithText(TextButton, l10n.updateLater), findsOneWidget);
      await tester.tap(find.text(l10n.updateLater));
      await tester.pumpAndSettle();
      await publish(newest);
      expect(find.text(l10n.updateAvailableTitle), findsNothing);
    }
    await publish(11, lowest: 10);
    expect(find.text(l10n.updateRequiredTitle), findsOneWidget);
    await publish(11);
    expect(find.text(l10n.updateRequiredTitle), findsNothing);
    expect(find.text('1'), findsOneWidget);
  });
}

/// Counts its taps, to show whether it was built afresh.
class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => _taps++),
    child: Text('$_taps'),
  );
}
