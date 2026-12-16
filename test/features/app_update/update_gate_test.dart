import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/config/app_version.dart';
import 'package:mre_quran/core/config/store_links.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/links/link_opener.dart';
import 'package:mre_quran/core/remote_config/remote_values.dart';
import 'package:mre_quran/core/remote_config/remote_values_provider.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/app_update/presentation/update_gate.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

/// Hands over [values] as Remote Config would, once started.
class _Source implements RemoteConfigSource {
  _Source(this.values);

  final RemoteValues values;

  @override
  Future<void> start(void Function(RemoteValues values) onValues) async =>
      onValues(values);
}

class _Links implements LinkOpener {
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return true;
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
}
