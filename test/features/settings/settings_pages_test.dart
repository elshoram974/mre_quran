import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/config/store_links.dart';
import 'package:mre_quran/core/features/app_feature.dart';
import 'package:mre_quran/core/links/link_opener.dart';
import 'package:mre_quran/core/push/push_providers.dart';
import 'package:mre_quran/core/remote_config/remote_values.dart';
import 'package:mre_quran/core/remote_config/remote_values_provider.dart';
import 'package:mre_quran/features/rating/application/rating_providers.dart';
import 'package:mre_quran/features/rating/domain/rating_state.dart';
import 'package:mre_quran/core/sharing/sharer.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_tile_card.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/features/settings/presentation/offline_hub_page.dart';
import 'package:mre_quran/features/settings/presentation/offline_settings_page.dart';
import 'package:mre_quran/features/settings/presentation/privacy_settings_page.dart';
import 'package:mre_quran/features/settings/presentation/settings_page.dart';
import 'package:mre_quran/features/settings/presentation/view_settings_page.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../helpers/fake_push.dart';
import '../../helpers/memory_rating_repository.dart';
import '../../helpers/memory_settings_repository.dart';
import '../../helpers/rating_app.dart' show RecordingLinks;

Future<MemorySettingsRepository> _pump(
  WidgetTester tester,
  Widget page, {
  String locale = 'ar',
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeData? theme,
  Uri? policy,
  List<String>? visited,
  List<StoreLink> stores = const [],
  Sharer? sharer,
  List<Override> overrides = const [],
  AppSettings? settings,
  RemoteValues remote = const RemoteValues(
    contactEmail: 'help@example.org',
    contactWhatsApp: '201000000000',
    received: true,
  ),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final repository = MemorySettingsRepository()
    ..settings = settings ?? AppSettings(localeCode: locale);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(body: page),
      ),
      // Whatever a tile opens is only noted here.
      GoRoute(
        path: '/:a',
        builder: (_, state) {
          visited?.add(state.uri.path);
          return const Scaffold(body: Text('opened'));
        },
      ),
      GoRoute(
        path: '/:a/:b/:c',
        builder: (_, state) {
          visited?.add(state.uri.path);
          return const Scaffold(body: Text('opened'));
        },
      ),
      GoRoute(
        path: '/:a/:b',
        builder: (_, state) {
          visited?.add(state.uri.path);
          return const Scaffold(body: Text('opened'));
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(repository),
        privacyPolicyProvider.overrideWithValue(policy),
        remoteConfigSourceProvider.overrideWithValue(_Remote(remote)),
        storeLinksProvider.overrideWithValue(stores),
        if (sharer != null) sharerProvider.overrideWithValue(sharer),
        ...overrides,
      ],
      child: MaterialApp.router(
        routerConfig: router,
        locale: Locale(locale),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: theme ?? AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

/// Remote Config saying [values].
class _Remote implements RemoteConfigSource {
  const _Remote(this.values);

  final RemoteValues values;

  @override
  Future<void> start(void Function(RemoteValues values) onValues) async =>
      onValues(values);
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  // The version comes from the platform (pubspec.yaml's, through the build).
  setUp(
    () => PackageInfo.setMockInitialValues(
      appName: 'Mushafi',
      packageName: 'net.mrecode.mre_quran',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    ),
  );

  group('the list of settings', () {
    for (final (locale, tiles) in [
      (
        'ar',
        [
          'المصحف والعرض',
          'العرض',
          'بدون إنترنت',
          'المواقيت والتنبيهات',
          'صوت الأذان',
          'الإقامة',
          'التذكيرات',
          'أدوات الشاشة الرئيسية',
          'الخصوصية',
        ],
      ),
      (
        'en',
        [
          'Mushaf and display',
          'Display',
          'Offline',
          'Times and alerts',
          'Adhan sound',
          'The iqama',
          'Reminders',
          'Home-screen widgets',
          'Privacy',
        ],
      ),
    ]) {
      testWidgets('names what can be set in $locale, with the view on its '
          'own', (tester) async {
        await _pump(tester, const SettingsPage(), locale: locale);
        // Nothing is set on this page: it only leads to what is.
        expect(find.byType(Switch), findsNothing);
        for (final title in tiles) {
          await _reveal(tester, find.text(title));
          expect(find.text(title), findsOneWidget);
        }
      });
    }

    testWidgets('the view, the adhan, the iqama, the prayer alarms, the '
        'offline pages, the widgets and privacy each open a page of their '
        'own', (tester) async {
      final visited = <String>[];
      await _pump(tester, const SettingsPage(), visited: visited);
      final paths = {
        'العرض': AppRoute.settingsView.path,
        'بدون إنترنت': AppRoute.settingsDownloads.path,
        'صوت الأذان': AppRoute.adhan.path,
        'الإقامة': AppRoute.iqama.path,
        'منبهات الصلاة': AppRoute.prayerAlarms.path,
        'أدوات الشاشة الرئيسية': AppRoute.widgets.path,
        'الخصوصية': AppRoute.settingsPrivacy.path,
      };
      for (final entry in paths.entries) {
        await _reveal(tester, find.text(entry.key));
        await tester.tap(find.text(entry.key));
        await tester.pumpAndSettle();
        expect(visited.last, entry.value);
        router(tester).pop();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('the offline page leads to the Mushaf, the tafsirs and the '
        'recitations, a row each', (tester) async {
      final visited = <String>[];
      await _pump(tester, const OfflineHubPage(), visited: visited);
      for (final entry in {
        'المصحف المطبوع': AppRoute.settingsOffline.path,
        'التفاسير': AppRoute.settingsTafsirDownloads.path,
        'تخزين التلاوة': AppRoute.recitationStorage.path,
      }.entries) {
        await tester.tap(find.text(entry.key));
        await tester.pumpAndSettle();
        expect(visited.last, entry.value);
        router(tester).pop();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('the iqama sits right under the adhan', (tester) async {
      await _pump(tester, const SettingsPage());
      final adhan = tester.getRect(
        find.widgetWithText(AppTileCard, 'صوت الأذان'),
      );
      final iqama = tester.getRect(find.widgetWithText(AppTileCard, 'الإقامة'));
      expect(iqama.top, adhan.bottom + AppTokens.spaceMedium);
    });

    for (final (name, features, adhan, iqama) in [
      ('without the adhan', ['prayer_times'], false, true),
      ('without the prayer times', ['adhkar', 'adhan'], false, false),
    ]) {
      testWidgets('$name, the iqama follows its own page\'s switch', (
        tester,
      ) async {
        await _pump(
          tester,
          const SettingsPage(),
          remote: RemoteValues(features: Features.of(features), received: true),
        );
        expect(find.text('صوت الأذان'), adhan ? findsOneWidget : findsNothing);
        expect(find.text('الإقامة'), iqama ? findsOneWidget : findsNothing);
      });
    }

    testWidgets('the contact tiles and the version stay at the end', (
      tester,
    ) async {
      await _pump(tester, const SettingsPage());
      await _reveal(tester, find.text('تواصل معنا'));
      expect(find.text('واتساب'), findsOneWidget);
      await _reveal(tester, find.textContaining('الإصدار'));
    });

    testWidgets('a contact line that is not given is not shown', (
      tester,
    ) async {
      await _pump(
        tester,
        const SettingsPage(),
        remote: const RemoteValues(
          contactEmail: 'help@example.org',
          received: true,
        ),
      );
      await _reveal(tester, find.textContaining('الإصدار'));
      expect(find.text('تواصل معنا'), findsOneWidget);
      expect(find.text('واتساب'), findsNothing);
    });

    testWidgets('with neither, there is no contact section', (tester) async {
      await _pump(tester, const SettingsPage(), remote: const RemoteValues());
      await _reveal(tester, find.textContaining('الإصدار'));
      expect(find.text('تواصل معنا'), findsNothing);
      expect(find.text('واتساب'), findsNothing);
    });

    testWidgets('sharing the app is offered when a store has it, and sends '
        'every store\'s link', (tester) async {
      final sharer = _RecordingSharer();
      await _pump(
        tester,
        const SettingsPage(),
        stores: const [
          StoreLink('Google Play', 'https://play.google.com/store/apps/x'),
          StoreLink('App Store', 'https://apps.apple.com/app/x'),
        ],
        sharer: sharer,
      );
      await _reveal(tester, find.text('شارك التطبيق'));
      await tester.tap(find.text('شارك التطبيق'));
      await tester.pumpAndSettle();
      final text = sharer.texts.single;
      expect(text, contains('مصحفي'));
      expect(
        text,
        contains('Google Play: https://play.google.com/store/apps/x'),
      );
      expect(text, contains('App Store: https://apps.apple.com/app/x'));
      expect(text, isNot(contains('AppGallery')));
    });

    testWidgets('with no store address there is nothing to share, so no '
        'tile', (tester) async {
      await _pump(tester, const SettingsPage());
      await _reveal(tester, find.textContaining('الإصدار'));
      expect(find.text('شارك التطبيق'), findsNothing);
    });

    group('rating the app', () {
      const page = 'https://play.google.com/store/apps/details?id=net.x.app';

      Future<(RecordingLinks, MemoryRatingRepository)> pump(
        WidgetTester tester, {
        String locale = 'ar',
        AppStore store = AppStore.google,
        String url = page,
        bool opens = true,
        ThemeData? theme,
        double textScale = 1,
        Size size = const Size(390, 844),
      }) async {
        final links = RecordingLinks(result: opens);
        final rating = MemoryRatingRepository();
        await _pump(
          tester,
          const SettingsPage(),
          locale: locale,
          theme: theme,
          textScale: textScale,
          size: size,
          overrides: [
            appStoreProvider.overrideWith((ref) async => store),
            storeUrlProvider.overrideWith((ref, _) => url),
            linkOpenerProvider.overrideWithValue(links),
            ratingRepositoryProvider.overrideWithValue(rating),
          ],
        );
        return (links, rating);
      }

      testWidgets('Arabic: a row that opens the store\'s own app at the '
          'page, and is not asked for again', (tester) async {
        final (links, rating) = await pump(tester);
        await _reveal(tester, find.text('قيّم التطبيق'));
        expect(
          find.text('شاركنا رأيك في صفحة التطبيق بالمتجر'),
          findsOneWidget,
        );
        await tester.tap(find.text('قيّم التطبيق'));
        await tester.pumpAndSettle();
        expect(links.opened, [Uri.parse('market://details?id=net.x.app')]);
        expect(rating.state.rated, isTrue);
      });

      testWidgets('English; when the store\'s own app does not open it the '
          'page does', (tester) async {
        final links = RecordingLinks(result: false);
        await _pump(
          tester,
          const SettingsPage(),
          locale: 'en',
          overrides: [
            appStoreProvider.overrideWith((ref) async => AppStore.google),
            storeUrlProvider.overrideWith((ref, _) => page),
            linkOpenerProvider.overrideWithValue(links),
            ratingRepositoryProvider.overrideWithValue(
              MemoryRatingRepository(),
            ),
          ],
        );
        await _reveal(tester, find.text('Rate the app'));
        await tester.tap(find.text('Rate the app'));
        await tester.pumpAndSettle();
        expect(links.opened, [
          Uri.parse('market://details?id=net.x.app'),
          Uri.parse(page),
        ]);
        expect(find.text('Could not open the store page'), findsOneWidget);
      });

      testWidgets('on the App Store it asks for the review sheet', (
        tester,
      ) async {
        final (links, _) = await pump(
          tester,
          locale: 'en',
          store: AppStore.apple,
          url: 'https://apps.apple.com/app/id123',
        );
        await _reveal(tester, find.text('Rate the app'));
        await tester.tap(find.text('Rate the app'));
        await tester.pumpAndSettle();
        expect(links.opened, [
          Uri.parse('https://apps.apple.com/app/id123?action=write-review'),
        ]);
      });

      testWidgets('on AppGallery it opens its page', (tester) async {
        final (links, _) = await pump(
          tester,
          locale: 'en',
          store: AppStore.huawei,
          url: 'https://appgallery.huawei.com/app/C123',
        );
        await _reveal(tester, find.text('Rate the app'));
        await tester.tap(find.text('Rate the app'));
        await tester.pumpAndSettle();
        expect(links.opened, [
          Uri.parse('https://appgallery.huawei.com/app/C123'),
        ]);
      });

      testWidgets('with no page in the store there is no row', (tester) async {
        await pump(tester, url: '');
        await _reveal(tester, find.textContaining('الإصدار'));
        expect(find.text('قيّم التطبيق'), findsNothing);
      });

      for (final (name, size, scale, theme) in [
        ('compact, large text, dark', const Size(320, 640), 2.0, AppTheme.dark),
        ('medium', const Size(700, 900), 1.0, AppTheme.light),
        ('expanded, dark', const Size(1100, 800), 1.0, AppTheme.dark),
      ]) {
        testWidgets('fits when $name', (tester) async {
          await pump(tester, size: size, textScale: scale, theme: theme);
          await _reveal(tester, find.text('قيّم التطبيق'));
          expect(tester.takeException(), isNull);
          expect(
            tester.getSize(find.byType(AppTileCard).first).height,
            greaterThanOrEqualTo(AppTokens.minTarget),
          );
        });
      }

      testWidgets('what the person rated is kept', (tester) async {
        final rating = MemoryRatingRepository(const RatingState(opens: 4));
        await _pump(
          tester,
          const SettingsPage(),
          overrides: [
            appStoreProvider.overrideWith((ref) async => AppStore.google),
            storeUrlProvider.overrideWith((ref, _) => page),
            linkOpenerProvider.overrideWithValue(RecordingLinks()),
            ratingRepositoryProvider.overrideWithValue(rating),
          ],
        );
        // This open was counted when the page asked for the rating state.
        await _reveal(tester, find.text('قيّم التطبيق'));
        await tester.tap(find.text('قيّم التطبيق'));
        await tester.pumpAndSettle();
        expect(rating.state.opens, 5);
        expect(rating.state.rated, isTrue);
      });
    });

    for (final (name, size, scale) in [
      ('compact, large text', const Size(320, 640), 2.0),
      ('medium', const Size(700, 900), 1.0),
      ('expanded', const Size(1100, 800), 1.0),
    ]) {
      testWidgets('fits when $name', (tester) async {
        await _pump(
          tester,
          const SettingsPage(),
          size: size,
          textScale: scale,
          theme: AppTheme.dark,
        );
        await _reveal(tester, find.textContaining('الإصدار'));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the view page', () {
    testWidgets('has a slider for the Mushaf text and one for the adhkar '
        'text, and each keeps its own size', (tester) async {
      final repository = await _pump(tester, const ViewSettingsPage());
      await _reveal(tester, find.text('حجم خط المصحف'));
      expect(find.text('حجم خط الأذكار والتفسير وصفة الصلاة'), findsOneWidget);
      final sliders = find.byType(Slider);
      expect(sliders, findsNWidgets(2));
      // Drag the adhkar slider to its far end (the larger size).
      await tester.drag(sliders.last, const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(repository.settings.adhkarFontScale, greaterThan(1.3));
      expect(repository.settings.readerFontScale, 1);
      await tester.drag(sliders.first, const Offset(400, 0));
      await tester.pumpAndSettle();
      expect(repository.settings.readerFontScale, lessThan(1));
    });

    testWidgets('says when the app chose the text because it was offline, '
        'and the person\'s own choice ends it', (tester) async {
      final repository = await _pump(
        tester,
        const ViewSettingsPage(),
        settings: const AppSettings(
          readerMode: ReaderMode.text,
          textUntilOnline: true,
        ),
      );
      await _reveal(tester, find.text('طريقة العرض'));
      expect(
        find.textContaining('لأن الصفحات المطبوعة تحتاج الإنترنت'),
        findsOne,
      );
      await tester.tap(find.text('طريقة العرض'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('المصحف المطبوع').last);
      await tester.pumpAndSettle();
      expect(repository.settings.readerMode, ReaderMode.printed);
      expect(repository.settings.textUntilOnline, isFalse);
      expect(
        find.textContaining('لأن الصفحات المطبوعة تحتاج الإنترنت'),
        findsNothing,
      );
    });

    testWidgets('text the person chose carries no such note', (tester) async {
      await _pump(
        tester,
        const ViewSettingsPage(),
        settings: const AppSettings(readerMode: ReaderMode.text),
      );
      await _reveal(tester, find.text('طريقة العرض'));
      expect(
        find.textContaining('لأن الصفحات المطبوعة تحتاج الإنترنت'),
        findsNothing,
      );
    });

    testWidgets('changes the language and the digits', (tester) async {
      final repository = await _pump(tester, const ViewSettingsPage());
      await _reveal(tester, find.text('الأرقام العربية'));
      await tester.tap(find.text('الأرقام العربية'));
      await tester.pumpAndSettle();
      expect(repository.settings.useArabicDigits, isFalse);
      // The language is above the digits.
      await tester.scrollUntilVisible(
        find.text('اللغة'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('اللغة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English').last);
      await tester.pumpAndSettle();
      expect(repository.settings.localeCode, 'en');
      // English is always written with Western digits: with the app and its
      // widgets in English there is no digit shape left to choose.
      expect(find.text('الأرقام العربية'), findsNothing);
      expect(find.text('Arabic-Indic digits'), findsNothing);
    });

    testWidgets('opens on the Mushaf, and the person can choose the last '
        'tab', (tester) async {
      final repository = await _pump(tester, const ViewSettingsPage());
      await _reveal(tester, find.text('عند فتح التطبيق'));
      await tester.tap(find.text('عند فتح التطبيق'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('آخر تبويب').last);
      await tester.pumpAndSettle();
      expect(repository.settings.startupBehavior, StartupBehavior.lastTab);
    });

    testWidgets('turns the page turn and the reduced motion on', (
      tester,
    ) async {
      final repository = await _pump(tester, const ViewSettingsPage());
      expect(repository.settings.pageTurn, PageTurnStyle.auto);
      await _reveal(tester, find.text('تقليب واقعي للصفحات'));
      // Automatic until the person chooses.
      expect(find.text('تلقائي'), findsWidgets);
      await tester.tap(find.text('تقليب واقعي للصفحات'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'كالورق مع الصفحتين المتقابلتين وعلى الجهاز اللوحي، '
          'وانزلاق بسيط على الهاتف.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('مفعّل').last);
      await tester.pumpAndSettle();
      expect(repository.settings.pageTurn, PageTurnStyle.realistic);
      await tester.tap(find.text('تقليب واقعي للصفحات'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('متوقف').last);
      await tester.pumpAndSettle();
      expect(repository.settings.pageTurn, PageTurnStyle.slide);
      await _reveal(tester, find.text('تقليل الحركة'));
      await tester.tap(find.text('تقليل الحركة'));
      await tester.pumpAndSettle();
      expect(repository.settings.reduceMotion, isTrue);
    });

    testWidgets('keeps what has nothing to do with the view away', (
      tester,
    ) async {
      await _pump(tester, const ViewSettingsPage());
      expect(find.text('تقارير الأعطال'), findsNothing);
      expect(find.text('التذكيرات'), findsNothing);
    });
  });

  group('the privacy page', () {
    testWidgets('turns crash reports off, and offers the policy when there '
        'is one', (tester) async {
      final repository = await _pump(
        tester,
        const PrivacySettingsPage(),
        policy: Uri.parse('https://example.test/privacy'),
      );
      expect(repository.settings.crashReportsEnabled, isTrue);
      await tester.tap(find.text('تقارير الأعطال'));
      await tester.pumpAndSettle();
      expect(repository.settings.crashReportsEnabled, isFalse);
      expect(find.text('سياسة الخصوصية'), findsOneWidget);
    });

    testWidgets('switches the announcements, where the phone can receive', (
      tester,
    ) async {
      final repository = await _pump(
        tester,
        const PrivacySettingsPage(),
        overrides: [pushPlatformProvider.overrideWithValue(FakePush())],
      );
      expect(repository.settings.announcementsEnabled, isTrue);
      await tester.tap(find.text('إشعارات أخبار التطبيق'));
      await tester.pumpAndSettle();
      expect(repository.settings.announcementsEnabled, isFalse);
    });

    testWidgets('offers no announcements switch where it cannot', (
      tester,
    ) async {
      await _pump(tester, const PrivacySettingsPage());
      expect(find.text('إشعارات أخبار التطبيق'), findsNothing);
    });

    testWidgets('opens the policy inside the app', (tester) async {
      final visited = <String>[];
      await _pump(tester, const PrivacySettingsPage(), visited: visited);
      await tester.tap(find.text('سياسة الخصوصية'));
      await tester.pumpAndSettle();
      expect(visited, ['/settings/privacy/policy']);
    });

    testWidgets('leaves out the licences when they are turned off', (
      tester,
    ) async {
      await _pump(
        tester,
        const PrivacySettingsPage(),
        remote: RemoteValues(features: Features.of(['adhkar']), received: true),
      );
      expect(find.text('سياسة الخصوصية'), findsOneWidget);
      expect(find.text('التراخيص والمصادر'), findsNothing);
    });

    testWidgets('holds the licences and sources, beside the policy', (
      tester,
    ) async {
      final visited = <String>[];
      await _pump(
        tester,
        const PrivacySettingsPage(),
        policy: Uri.parse('https://example.test/privacy'),
        visited: visited,
      );
      expect(
        tester.getTopLeft(find.text('سياسة الخصوصية')).dy,
        lessThan(tester.getTopLeft(find.text('التراخيص والمصادر')).dy),
      );
      await tester.tap(find.text('التراخيص والمصادر'));
      await tester.pumpAndSettle();
      expect(visited, ['/licences']);
    });
  });

  group('every page fits', () {
    final pages = <String, Widget>{
      'view': const ViewSettingsPage(),
      'privacy': const PrivacySettingsPage(),
      'offline': const OfflineSettingsPage(),
    };
    for (final entry in pages.entries) {
      for (final (name, locale, size, scale, theme) in [
        (
          'compact, large text',
          'ar',
          const Size(320, 640),
          2.0,
          AppTheme.light,
        ),
        ('English, dark', 'en', const Size(390, 844), 1.0, AppTheme.dark),
        ('expanded', 'en', const Size(1100, 800), 1.0, AppTheme.light),
      ]) {
        testWidgets('${entry.key}: $name', (tester) async {
          await _pump(
            tester,
            entry.value,
            locale: locale,
            size: size,
            textScale: scale,
            theme: theme,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}

/// The router the page under test sits in.
GoRouter router(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).first));

class _RecordingSharer implements Sharer {
  final List<String> texts = [];

  @override
  Future<void> shareVideos(List<String> paths) async {}

  @override
  Future<void> shareVideo(String path) async {}

  @override
  Future<void> shareAudio(String path) async {}

  @override
  Future<void> shareText(String text) async => texts.add(text);

  @override
  Future<void> shareImages(List<SharedImage> images, {String? text}) async {}
}
