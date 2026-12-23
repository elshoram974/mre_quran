import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html;
import 'package:mre_quran/core/config/app_config.dart';
import 'package:mre_quran/core/remote_config/remote_values.dart';
import 'package:mre_quran/features/privacy/application/consent_gate.dart';
import 'package:mre_quran/features/privacy/data/policy_repository.dart';
import 'package:mre_quran/features/privacy/data/policy_sources.dart';
import 'package:mre_quran/features/privacy/domain/consent_rules.dart';
import 'package:mre_quran/features/privacy/domain/privacy_policy.dart';

import '../../helpers/privacy_fakes.dart';

void main() {
  group('the page', () {
    final bundled = File('assets/legal/privacy.html').readAsStringSync();

    test('bundled, is the app\'s version and holds both languages', () {
      final policy = PrivacyPolicy.parse(bundled)!;
      expect(policy.version, AppConfig.privacyPolicyVersion);
      expect(policy.sectionFor('ar'), contains('تقارير الأعطال'));
      expect(policy.sectionFor('ar'), isNot(contains('Crash reports')));
      expect(policy.sectionFor('en'), contains('Crash reports'));
      expect(policy.sectionFor('en'), contains('Last updated'));
      expect(policy.sectionFor('en'), isNot(contains('آخر تحديث')));
    });

    test('is cut at its headings, losing no words', () {
      final policy = PrivacyPolicy.parse(bundled)!;
      for (final language in PrivacyPolicy.languages) {
        final (:intro, :parts) = policy.partsFor(language);
        expect(parts.length, greaterThan(8), reason: language);
        expect(intro, isNotEmpty, reason: language);
        String words(String markup) =>
            html.parseFragment(markup).text!.replaceAll(RegExp(r'\s'), '');
        expect(
          [
            words(intro),
            for (final part in parts)
              words('<h2>${part.title}</h2>${part.body}'),
          ].join(),
          words(policy.sectionFor(language)),
          reason: language,
        );
      }
    });

    final hosted = File('../mre_quran_global/privacy/index.html');
    test(
      'bundled, is the hosted page',
      () => expect(bundled, hosted.readAsStringSync()),
      skip: hosted.existsSync() ? null : 'mre_quran_global is not beside',
    );

    test('that is something else is not taken for the policy', () {
      expect(
        PrivacyPolicy.parse('<html>sign in to the network</html>'),
        isNull,
      );
      expect(PrivacyPolicy.parse(page(1).replaceAll('lang="en"', '')), isNull);
    });
  });

  group('the repository', () {
    Future<List<int>> read(
      PolicyRepository repository, {
      int required = 1,
    }) async => [
      await for (final policy in repository.watch(
        Uri.parse('https://example.test/privacy/'),
        required: required,
      ))
        policy.version,
    ];

    PolicyRepository repository(MemoryPolicyCache cache, PolicyFetcher f) =>
        PolicyRepository(
          cache: cache,
          fetcher: f,
          bundled: () async => page(1),
        );

    test('fetches the first time, then serves what it kept', () async {
      final cache = MemoryPolicyCache();
      final fetcher = FakeFetcher(page(1));
      expect(await read(repository(cache, fetcher)), [1, 1]);
      expect(cache.page, page(1));
      expect(await read(repository(cache, fetcher)), [1]);
      expect(fetcher.asked, 1);
    });

    test('fetches again only for a newer version', () async {
      final cache = MemoryPolicyCache(page(1));
      final fetcher = FakeFetcher(page(2));
      expect(await read(repository(cache, fetcher)), [1]);
      expect(fetcher.asked, 0);
      expect(await read(repository(cache, fetcher), required: 2), [1, 2]);
      expect(cache.page, page(2));
    });

    test('asks again for a kept copy whose version was taken back', () async {
      final cache = MemoryPolicyCache(page(3));
      expect(await read(repository(cache, FakeFetcher(page(2))), required: 2), [
        3,
        2,
      ]);
      expect(cache.page, page(2));
    });

    test('offline at first, gives the bundled text and keeps none', () async {
      final cache = MemoryPolicyCache();
      expect(await read(repository(cache, FakeFetcher(null))), [1]);
      expect(cache.page, isNull);
    });

    test('a file cache keeps the page', () async {
      final folder = Directory.systemTemp.createTempSync('policy');
      addTearDown(() => folder.deleteSync(recursive: true));
      final cache = FilePolicyCache(directory: () async => folder);
      expect(await cache.read(), isNull);
      await cache.write(page(3));
      expect(await cache.read(), page(3));
    });
  });

  group('consent first', () {
    test('is asked of AppGallery and of Android without Google services', () {
      bool first(AppStore store, {required bool google}) =>
          consentComesFirst(store: store, googleServices: google);
      expect(first(AppStore.huawei, google: true), isTrue);
      expect(first(AppStore.huawei, google: false), isTrue);
      expect(first(AppStore.google, google: false), isTrue);
      expect(first(AppStore.google, google: true), isFalse);
      expect(first(AppStore.apple, google: true), isFalse);
    });

    Future<(bool, int)> ensure(
      MemoryConsentRepository consent, {
      AppStore store = AppStore.huawei,
    }) async {
      var shown = 0;
      final asked = await ensureConsent(
        consent: consent,
        showScreen: () async {
          shown++;
          return 2;
        },
        store: () async => store,
        googleServices: () async => true,
      );
      return (asked, shown);
    }

    test('shows the screen once and keeps the version read', () async {
      final consent = MemoryConsentRepository();
      expect(await ensure(consent), (true, 1));
      expect(consent.accepted, 2);
      expect(await ensure(consent), (false, 0));
    });

    test('elsewhere notes the version the install started with', () async {
      final consent = MemoryConsentRepository();
      expect(await ensure(consent, store: AppStore.google), (false, 0));
      expect(consent.accepted, isNull);
      expect(consent.seen, AppConfig.privacyPolicyVersion);
    });

    test('waits on the screen before it returns', () async {
      var done = false;
      final agreed = Completer<int>();
      final asked = ensureConsent(
        consent: MemoryConsentRepository(),
        showScreen: () => agreed.future,
        store: () async => AppStore.huawei,
        googleServices: () async => false,
      ).then((_) => done = true);
      await Future<void>.delayed(Duration.zero);
      expect(done, isFalse);
      agreed.complete(1);
      await asked;
      expect(done, isTrue);
    });
  });

  group('nothing is collected before consent', () {
    test('Crashlytics does not start by itself on either platform', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(
        manifest,
        matches(
          RegExp(
            r'firebase_crashlytics_collection_enabled"\s+android:value="false"',
          ),
        ),
      );
      expect(
        File('ios/Runner/Info.plist').readAsStringSync(),
        matches(
          RegExp(r'FirebaseCrashlyticsCollectionEnabled</key>\s+<false/>'),
        ),
      );
    });

    test('main asks before Firebase starts', () {
      final main = File('lib/main.dart').readAsStringSync();
      final asked = main.indexOf('await ensureConsent(');
      expect(asked, greaterThan(0));
      expect(asked, lessThan(main.indexOf('await _start(')));
      expect(
        main.indexOf('Firebase.initializeApp'),
        greaterThan(main.indexOf('Future<void> _start(')),
      );
    });
  });
}
