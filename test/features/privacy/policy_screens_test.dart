import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/remote_config/remote_values.dart';
import 'package:mre_quran/core/remote_config/remote_values_provider.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/privacy/application/privacy_providers.dart';
import 'package:mre_quran/features/privacy/presentation/consent_app.dart';
import 'package:mre_quran/features/privacy/presentation/policy_update_gate.dart';
import 'package:mre_quran/features/privacy/presentation/privacy_policy_page.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/privacy_fakes.dart';

class _Source implements RemoteConfigSource {
  _Source(this.version);

  final int version;
  late void Function(RemoteValues values) _onValues;

  @override
  Future<void> start(void Function(RemoteValues values) onValues) async {
    _onValues = onValues;
    change(version);
  }

  void change(int version) =>
      _onValues(RemoteValues(privacyPolicyVersion: version, received: true));
}

class _SlowFetcher extends FakeFetcher {
  _SlowFetcher() : super(null);

  final answer = Completer<String>();

  @override
  Future<String> fetch(Uri address) => answer.future;
}

List<Override> _policy({
  FakeFetcher? fetcher,
  MemoryConsentRepository? consent,
}) => [
  policyCacheProvider.overrideWithValue(MemoryPolicyCache()),
  policyFetcherProvider.overrideWithValue(fetcher ?? FakeFetcher(null)),
  bundledPolicyProvider.overrideWithValue(() async => page(1)),
  consentRepositoryProvider.overrideWithValue(
    consent ?? MemoryConsentRepository(),
  ),
];

void _size(WidgetTester tester, Size size, [double scale = 1]) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

const _layouts = [
  ('compact, Arabic, large text', 'ar', Size(320, 640), 2.0, false),
  ('English, dark', 'en', Size(390, 844), 1.0, true),
  ('medium', 'ar', Size(700, 900), 1.0, false),
  ('expanded, English', 'en', Size(1200, 800), 1.0, false),
  ('short landscape, large text', 'ar', Size(640, 360), 2.0, false),
];

void main() {
  group('the consent screen', () {
    for (final (name, language, size, scale, dark) in _layouts) {
      testWidgets('fits: $name', (tester) async {
        _size(tester, size, scale);
        int? agreed;
        await tester.pumpWidget(
          ConsentApp(
            settings: AppSettings(
              localeCode: language,
              theme: dark ? AppThemePreference.dark : AppThemePreference.sepia,
            ),
            onLocaleChanged: (_, _) async {},
            onAgreed: (version) => agreed = version,
            overrides: _policy(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.textContaining(
            language == 'ar' ? 'باختصار' : 'In short',
            findRichText: true,
          ),
          findsOneWidget,
        );
        await tester.tap(
          find.text(language == 'ar' ? 'أوافق وأتابع' : 'Agree and continue'),
        );
        expect(agreed, 1);
        // Firebase's values are no part of this screen.
        expect(
          ProviderScope.containerOf(tester.element(find.byType(Scaffold)))
              .read(remoteConfigSourceProvider),
          isA<NoRemoteConfigSource>(),
        );
      });
    }

    testWidgets('declined, explains and closes the app', (tester) async {
      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call.method);
          return null;
        },
      );
      var agreed = false;
      await tester.pumpWidget(
        ConsentApp(
          settings: const AppSettings(),
          onLocaleChanged: (_, _) async {},
          onAgreed: (_) => agreed = true,
          overrides: _policy(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('لا أوافق'));
      await tester.pumpAndSettle();
      expect(find.text('لا يمكن المتابعة دون موافقتك'), findsOneWidget);
      await tester.tap(find.text('إغلاق التطبيق'));
      await tester.pumpAndSettle();
      expect(calls, contains('SystemNavigator.pop'));
      expect(agreed, isFalse);
      expect(find.text('أوافق وأتابع'), findsOneWidget);
    });

    testWidgets('turns to the other language', (tester) async {
      AppSettings? kept;
      await tester.pumpWidget(
        ConsentApp(
          settings: const AppSettings(),
          onLocaleChanged: (next, _) async => kept = next,
          onAgreed: (_) {},
          overrides: _policy(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('Before you start'), findsOneWidget);
      expect(kept!.localeCode, 'en');
    });
  });

  group('the updated policy', () {
    Future<MemoryConsentRepository> pump(
      WidgetTester tester, {
      required int version,
      String? served,
      FakeFetcher? fetcher,
      _Source? source,
    }) async {
      final consent = MemoryConsentRepository(seen: 1);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('the app')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ..._policy(
              fetcher: fetcher ?? FakeFetcher(served),
              consent: consent,
            ),
            remoteConfigSourceProvider.overrideWithValue(
              source ?? _Source(version),
            ),
            routerProvider.overrideWithValue(router),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            theme: AppTheme.light,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (_, child) => PolicyUpdateGate(child: child!),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return consent;
    }

    testWidgets('lies over the app until agreed to', (tester) async {
      final consent = await pump(tester, version: 2, served: page(2));
      expect(find.text('The privacy policy was updated'), findsOneWidget);
      expect(
        find.textContaining('In short 2', findRichText: true),
        findsOneWidget,
      );
      await tester.tap(find.text('Agree and continue'));
      await tester.pumpAndSettle();
      expect(find.text('The privacy policy was updated'), findsNothing);
      expect(consent.accepted, 2);
    });

    testWidgets('is not shown before its text can be had', (tester) async {
      await pump(tester, version: 2, served: page(1));
      expect(find.text('The privacy policy was updated'), findsNothing);
    });

    testWidgets('not had offline, is asked for again on return', (
      tester,
    ) async {
      final fetcher = FakeFetcher(null);
      await pump(tester, version: 2, fetcher: fetcher);
      expect(find.text('The privacy policy was updated'), findsNothing);
      fetcher.page = page(2);
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('The privacy policy was updated'), findsOneWidget);
    });

    testWidgets('goes when its version is taken back', (tester) async {
      final source = _Source(2);
      final consent = await pump(
        tester,
        version: 2,
        served: page(2),
        source: source,
      );
      expect(find.text('The privacy policy was updated'), findsOneWidget);
      source.change(1);
      await tester.pumpAndSettle();
      expect(find.text('The privacy policy was updated'), findsNothing);
      expect(consent.accepted, isNull);
    });

    testWidgets('taken back while it is fetched, is not shown', (tester) async {
      final source = _Source(2);
      final fetcher = _SlowFetcher();
      await pump(tester, version: 2, fetcher: fetcher, source: source);
      source.change(1);
      await tester.pumpAndSettle();
      fetcher.answer.complete(page(2));
      await tester.pumpAndSettle();
      expect(find.text('The privacy policy was updated'), findsNothing);
    });

    testWidgets('is not shown for the version already known', (tester) async {
      await pump(tester, version: 1, served: page(1));
      expect(find.text('The privacy policy was updated'), findsNothing);
    });
  });

  group('the policy page', () {
    for (final (name, language, size, scale, dark) in _layouts) {
      testWidgets('fits: $name', (tester) async {
        _size(tester, size, scale);
        await tester.pumpWidget(
          ProviderScope(
            overrides: _policy(),
            child: MaterialApp(
              locale: Locale(language),
              theme: dark ? AppTheme.dark : AppTheme.light,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const PrivacyPolicyPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.text(language == 'ar' ? 'الفتح في المتصفح' : 'Open in browser'),
          findsOneWidget,
        );
      });
    }
  });
}
