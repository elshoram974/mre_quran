import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/notifications/reminder_payload.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/prayer_hadith/application/prayer_hadith_providers.dart';
import 'package:mre_quran/features/prayer_hadith/application/prayer_hadith_text.dart';
import 'package:mre_quran/features/prayer_hadith/data/prayer_hadith_source.dart';
import 'package:mre_quran/features/prayer_hadith/domain/prayer_hadith.dart';
import 'package:mre_quran/features/prayer_hadith/presentation/prayer_hadith_page.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/memory_settings_repository.dart';
import '../../helpers/prayer_hadith_fixtures.dart';

/// The page a tap on a prayer hadith's notice opens, and what the notice
/// itself says.
void main() {
  Future<void> pump(
    WidgetTester tester,
    String id, {
    PrayerHadithSource? source,
    String locale = 'ar',
    Size size = const Size(390, 844),
    double textScale = 1,
    ThemeData? theme,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      initialLocation: AppRoute.prayerHadithPath(id),
      routes: [
        GoRoute(
          path: AppRoute.prayerHadith.path,
          builder: (_, state) =>
              PrayerHadithPage(id: state.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prayerHadithSourceProvider.overrideWithValue(
            source ?? DiskPrayerHadithSource(),
          ),
          // The language the digits follow is the settings', not the app's.
          settingsRepositoryProvider.overrideWithValue(
            MemorySettingsRepository()
              ..settings = AppSettings(
                readerMode: ReaderMode.text,
                localeCode: locale,
              ),
          ),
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
  }

  final book = DiskPrayerHadithSource.book();
  final wudu = book.byId('wudu-forgiven-until-prayer')!;

  group('the page', () {
    testWidgets('shows the words, who narrated them and where they are '
        'collected, in Arabic', (tester) async {
      await pump(tester, wudu.id);
      expect(find.text(wudu.text), findsOneWidget);
      expect(
        find.text(
          'الراوي: عثمان بن عفان رضي الله عنه · رواه البخاري (١٦٠) ومسلم (٢٢٧)',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('prayer-hadith-copy')), findsOneWidget);
    });

    testWidgets('says the same in English around the same Arabic words', (
      tester,
    ) async {
      await pump(tester, wudu.id, locale: 'en');
      expect(find.text(wudu.text), findsOneWidget);
      expect(
        find.text(
          'Narrated by Uthman ibn Affan · '
          'Recorded by al-Bukhari (160) and Muslim (227)',
        ),
        findsOneWidget,
      );
      expect(
        Directionality.of(tester.element(find.text(wudu.text))),
        TextDirection.ltr,
      );
    });

    testWidgets('fits a small phone in dark mode at text scale 2', (
      tester,
    ) async {
      await pump(
        tester,
        wudu.id,
        locale: 'en',
        textScale: 2,
        size: const Size(320, 640),
        theme: AppTheme.dark,
      );
      expect(tester.takeException(), isNull);
      expect(find.text(wudu.text), findsOneWidget);
    });

    testWidgets('fits a wide screen', (tester) async {
      await pump(tester, wudu.id, size: const Size(1100, 800));
      expect(tester.takeException(), isNull);
      expect(find.text(wudu.text), findsOneWidget);
    });

    testWidgets('is copied with its credit', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pump(tester, wudu.id);
      await tester.tap(find.byKey(const ValueKey('prayer-hadith-copy')));
      await tester.pumpAndSettle();
      expect(copied, startsWith(wudu.text));
      expect(copied, contains('رواه البخاري'));
    });

    testWidgets('says plainly when the hadith is not in the list', (
      tester,
    ) async {
      await pump(tester, 'gone-from-the-list');
      expect(find.text('هذا الحديث ليس في القائمة.'), findsOneWidget);
      expect(find.byKey(const ValueKey('prayer-hadith-copy')), findsNothing);
    });

    testWidgets('says plainly when the list cannot be read, and tries again', (
      tester,
    ) async {
      await pump(tester, wudu.id, source: BrokenPrayerHadithSource());
      expect(find.byKey(const ValueKey('prayer-hadith-copy')), findsNothing);
      expect(find.text(wudu.text), findsNothing);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
    });
  });

  group('the notice', () {
    testWidgets('has the words and their credit as its body, a title that '
        'names the prayer, and a payload that opens the page', (tester) async {
      late AppLocalizations ar;
      late AppLocalizations en;
      await tester.pumpWidget(
        Localizations(
          locale: const Locale('ar'),
          delegates: appLocalizationsDelegates,
          child: Builder(
            builder: (context) {
              ar = context.l10n;
              en = lookupAppLocalizations(const Locale('en'));
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      String number(int n) => '$n';
      expect(
        PrayerHadithText.title(ar, wudu, 'العشاء'),
        wudu.moment == HadithMoment.before
            ? 'حديث قبل صلاة العشاء'
            : 'حديث بعد صلاة العشاء',
      );
      expect(
        PrayerHadithText.title(en, wudu, 'Isha'),
        wudu.moment == HadithMoment.before
            ? 'A hadith before Isha'
            : 'A hadith after Isha',
      );
      expect(
        PrayerHadithText.body(en, wudu, number),
        '${wudu.text}\n'
        'Narrated by Uthman ibn Affan · '
        'Recorded by al-Bukhari (160) and Muslim (227)',
      );
      expect(ReminderPayload.hadithId(PrayerHadithText.payload(wudu)), wudu.id);
    });

    test('has a payload that names its hadith, and no other payload does', () {
      expect(
        ReminderPayload.hadithId(ReminderPayload.prayerHadith('a-b')),
        'a-b',
      );
      expect(ReminderPayload.hadithId('prayer-hadith:'), isNull);
      expect(ReminderPayload.hadithId(ReminderPayload.prayerTimes), isNull);
      expect(ReminderPayload.hadithId(ReminderPayload.adhkarHome), isNull);
      expect(
        ReminderPayload.surah(ReminderPayload.prayerHadith('a-b')),
        isNull,
      );
      expect(
        ReminderPayload.collectionId(ReminderPayload.prayerHadith('a-b')),
        isNull,
      );
    });

    test('has a path that keeps an odd id in one segment', () {
      expect(AppRoute.prayerHadithPath('a/b?c'), '/prayer-hadith/a%2Fb%3Fc');
    });
  });
}
