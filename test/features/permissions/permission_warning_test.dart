import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/app_prompt.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/permissions/application/permission_providers.dart';
import 'package:mre_quran/features/permissions/data/phone_platform.dart';
import 'package:mre_quran/features/permissions/domain/app_permission.dart';
import 'package:mre_quran/features/permissions/domain/phone_maker.dart';
import 'package:mre_quran/features/permissions/presentation/permission_guide_sheet.dart';
import 'package:mre_quran/features/permissions/presentation/permission_warning.dart';
import 'package:mre_quran/features/permissions/presentation/permission_watch.dart';
import 'package:mre_quran/features/prayer/application/prayer_alarms_provider.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/data/location_source.dart';
import 'package:mre_quran/features/settings/application/digits_provider.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/adhan_fixtures.dart';
import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/prayer_alarm_fixtures.dart';

class _Phone implements PhonePlatform {
  PhoneMaker brand = PhoneMaker.samsung;
  bool silent = false;
  int soundSettings = 0;

  @override
  Future<PhoneMaker> maker() async => brand;

  @override
  Future<bool> alarmVolumeIsZero() async => silent;

  @override
  Future<void> openSoundSettings() async => soundSettings++;
}

/// Everything the warnings ask of the phone, faked.
class _Fakes {
  final scheduler = FakeReminderScheduler();
  final alarms = FakePrayerAlarmPlatform();
  final adhan = FakeAdhanPlatform();
  final phone = _Phone();
}

late BuildContext _context;
late WidgetRef _ref;

Future<void> _pump(
  WidgetTester tester,
  _Fakes fakes, {
  String locale = 'ar',
  ThemeData? theme,
  double textScale = 1,
  Size size = const Size(390, 844),
  Widget Function(Widget child)? wrap,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final page = Consumer(
    builder: (context, ref, _) {
      _context = context;
      _ref = ref;
      return const Scaffold(body: SizedBox.expand());
    },
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        reminderSchedulerProvider.overrideWithValue(fakes.scheduler),
        prayerAlarmPlatformProvider.overrideWithValue(fakes.alarms),
        adhanPlatformProvider.overrideWithValue(fakes.adhan),
        phonePlatformProvider.overrideWithValue(fakes.phone),
        digitsFormatterProvider.overrideWithValue((value) => '$value'),
      ],
      child: MaterialApp(
        theme: theme ?? AppTheme.light,
        locale: Locale(locale),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: wrap?.call(page) ?? page,
      ),
    ),
  );
  await tester.pump();
}

/// Starts a warning; the dialog, when there is one, is on screen after.
Future<Future<bool>> _warn(
  WidgetTester tester,
  PermissionFeature feature, {
  bool turnedOn = false,
  String? note,
}) async {
  final warned = warnIfMissing(
    _context,
    _ref,
    feature,
    turnedOn: turnedOn,
    note: note,
  );
  await tester.pumpAndSettle();
  return warned;
}

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));

  testWidgets('a feature turned on without notifications says why and offers '
      'both ways', (tester) async {
    final fakes = _Fakes()..scheduler.allow = false;
    await _pump(tester, fakes);

    final warned = await _warn(
      tester,
      PermissionFeature.reminders,
      turnedOn: true,
      note: 'بقي المفتاح مغلقًا',
    );

    expect(find.byType(AppPrompt), findsOneWidget);
    expect(find.text(ar.permNotificationsTitle), findsOneWidget);
    expect(find.text(ar.permNotificationsReminders), findsOneWidget);
    expect(find.text('بقي المفتاح مغلقًا'), findsOneWidget);
    expect(find.text(ar.permHowTo), findsOneWidget);
    await tester.tap(find.text(ar.permAllow));
    await tester.pumpAndSettle();

    expect(await warned, isTrue);
    expect(fakes.scheduler.permissionRequests, 1);
    expect(find.byType(AppPrompt), findsNothing);
  });

  testWidgets('opened with it on it warns once a session; turned on, every '
      'time', (tester) async {
    final fakes = _Fakes()..scheduler.allow = false;
    await _pump(tester, fakes);

    final first = await _warn(tester, PermissionFeature.reminders);
    await tester.tap(find.text(ar.hintLater));
    await tester.pumpAndSettle();
    expect(await first, isTrue);

    expect(await (await _warn(tester, PermissionFeature.reminders)), isFalse);
    expect(find.byType(AppPrompt), findsNothing);

    await _warn(tester, PermissionFeature.reminders, turnedOn: true);
    expect(find.byType(AppPrompt), findsOneWidget);
  });

  testWidgets('nothing is said when everything is allowed', (tester) async {
    final fakes = _Fakes();
    await _pump(tester, fakes);

    final warned = await _warn(
      tester,
      PermissionFeature.prayerAlarms,
      turnedOn: true,
    );

    expect(await warned, isFalse);
    expect(find.byType(AppPrompt), findsNothing);
  });

  testWidgets('the battery is said on turning on, once, not on opening', (
    tester,
  ) async {
    final fakes = _Fakes()..adhan.unrestricted = false;
    await _pump(tester, fakes);

    expect(await (await _warn(tester, PermissionFeature.adhan)), isFalse);

    await _warn(tester, PermissionFeature.adhan, turnedOn: true);
    expect(find.text(ar.permBatteryTitle), findsOneWidget);
    await tester.tap(find.text(ar.hintLater));
    await tester.pumpAndSettle();

    expect(
      await (await _warn(tester, PermissionFeature.iqama, turnedOn: true)),
      isFalse,
    );
  });

  testWidgets('a silent alarm volume is said beside what comes first', (
    tester,
  ) async {
    final fakes = _Fakes()
      ..scheduler.allow = false
      ..phone.silent = true;
    await _pump(tester, fakes);

    await _warn(tester, PermissionFeature.prayerAlarms, turnedOn: true);

    expect(find.text(ar.permNotificationsAlarms), findsOneWidget);
    expect(find.text(ar.permVolumeBody), findsOneWidget);
  });

  testWidgets('a zero volume alone opens the sound settings', (tester) async {
    final fakes = _Fakes()..phone.silent = true;
    await _pump(tester, fakes);

    await _warn(tester, PermissionFeature.prayerAlarms, turnedOn: true);
    await tester.tap(find.text(ar.permSoundSettings));
    await tester.pumpAndSettle();

    expect(fakes.phone.soundSettings, 1);
  });

  testWidgets('«I do not know how» opens this phone’s steps first', (
    tester,
  ) async {
    final fakes = _Fakes()
      ..adhan.unrestricted = false
      ..phone.brand = PhoneMaker.huawei;
    // The steps name the app as the phone lists it: in the phone's language.
    tester.platformDispatcher.localeTestValue = const Locale('ar');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    await _pump(tester, fakes);

    await _warn(tester, PermissionFeature.adhan, turnedOn: true);
    await tester.tap(find.text(ar.permHowTo));
    await tester.pumpAndSettle();

    final guide = find.byType(PermissionGuideBody);
    expect(guide, findsOneWidget);
    expect(find.text(ar.guideThisPhone), findsOneWidget);
    expect(find.text('Huawei'), findsOneWidget);
    final app = ar.appTitle;
    final own = ar.guideBackgroundHuawei(app).split('\n').first;
    expect(find.textContaining(own.substring(0, 12)), findsWidgets);
    // Another phone's steps open with a tap.
    final samsung = ar.guideBackgroundSamsung(app).split('\n').last;
    expect(find.text(samsung), findsNothing);
    await tester.ensureVisible(find.text('Samsung'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Samsung'));
    await tester.pumpAndSettle();
    expect(find.text(samsung), findsOneWidget);
  });

  testWidgets('the guide’s buttons stand in this phone’s card, and open the '
      'maker’s page and the app’s', (tester) async {
    final fakes = _Fakes()
      ..adhan.unrestricted = false
      ..adhan.autostart = true
      ..phone.brand = PhoneMaker.xiaomi;
    await _pump(tester, fakes);
    unawaited(showPermissionGuide(_context, permission: AppPermission.battery));
    await tester.pumpAndSettle();

    await tester.tap(find.text(ar.guideOpenAutostart));
    await tester.tap(find.text(ar.guideOpenBattery));
    await tester.pumpAndSettle();
    expect(fakes.adhan.autostartOpened, 1);
    expect(fakes.adhan.settingsOpened, 1);
    // Above this phone's steps, and on no other phone's card.
    final first = ar.guideBackgroundXiaomi('x').split('\n').first;
    expect(
      tester.getRect(find.text(ar.guideOpenBattery)).bottom,
      lessThan(tester.getRect(find.textContaining(first.substring(0, 12))).top),
    );
    await tester.ensureVisible(find.text('Samsung'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Samsung'));
    await tester.pumpAndSettle();
    expect(find.text(ar.guideOpenBattery), findsOneWidget);
  });

  testWidgets('with no page of the maker’s, one button; notifications already '
      'allowed still open their settings', (tester) async {
    final fakes = _Fakes();
    await _pump(tester, fakes);
    unawaited(showPermissionGuide(_context, permission: AppPermission.battery));
    await tester.pumpAndSettle();
    expect(find.text(ar.guideOpenAutostart), findsNothing);
    Navigator.of(_context).pop();
    await tester.pumpAndSettle();

    unawaited(
      showPermissionGuide(_context, permission: AppPermission.notifications),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(ar.guideOpenNotifications));
    await tester.pumpAndSettle();
    expect(fakes.alarms.notificationSettingsOpened, 1);
  });

  testWidgets('a page watches once each time it comes on screen', (
    tester,
  ) async {
    final fakes = _Fakes()..scheduler.allow = false;
    var active = false;
    late StateSetter change;
    await _pump(
      tester,
      fakes,
      wrap: (child) => StatefulBuilder(
        builder: (context, setState) {
          change = setState;
          return PermissionWatch(
            feature: PermissionFeature.reminders,
            active: active,
            child: child,
          );
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppPrompt), findsNothing);

    // Turned on while looked at: the switch warns for itself.
    change(() => active = true);
    await tester.pumpAndSettle();
    expect(find.byType(AppPrompt), findsNothing);
  });

  testWidgets('a page opened with the feature on warns', (tester) async {
    final fakes = _Fakes()..scheduler.allow = false;
    await _pump(
      tester,
      fakes,
      wrap: (child) => PermissionWatch(
        feature: PermissionFeature.reminders,
        active: true,
        child: child,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(ar.permNotificationsReminders), findsOneWidget);
  });

  testWidgets('a refused place says why, with the way to the setting', (
    tester,
  ) async {
    final fakes = _Fakes();
    var retried = 0;
    await _pump(tester, fakes);
    final container = ProviderScope.containerOf(_context);
    container
        .read(locationProblemProvider.notifier)
        .set(LocationProblem.denied);

    final warned = warnLocation(_context, _ref, retry: () async => retried++);
    await tester.pumpAndSettle();
    expect(find.text(ar.permLocationTitle), findsOneWidget);
    expect(find.text(ar.permLocationPrivacy), findsOneWidget);
    await tester.tap(find.text(ar.permLocationRetry));
    await tester.pumpAndSettle();

    expect(await warned, isTrue);
    expect(retried, 1);
  });

  testWidgets('no dialog for a place that only had no fix', (tester) async {
    await _pump(tester, _Fakes());
    ProviderScope.containerOf(_context)
        .read(locationProblemProvider.notifier)
        .set(LocationProblem.noFix);

    expect(await warnLocation(_context, _ref, retry: () async {}), isFalse);
  });

  for (final (name, theme, locale, size, scale) in [
    (
      'compact Arabic large text',
      AppTheme.light,
      'ar',
      const Size(320, 568),
      2.0,
    ),
    ('compact English dark', AppTheme.dark, 'en', const Size(360, 640), 1.0),
    ('medium dark', AppTheme.dark, 'ar', const Size(700, 1000), 1.3),
    ('expanded English', AppTheme.light, 'en', const Size(1280, 800), 1.0),
    (
      'iOS compact large text',
      AppTheme.light.copyWith(platform: TargetPlatform.iOS),
      'ar',
      const Size(320, 568),
      2.0,
    ),
  ]) {
    testWidgets('the warning and the guide fit $name', (tester) async {
      final fakes = _Fakes()
        ..scheduler.allow = false
        ..phone.brand = PhoneMaker.xiaomi;
      await _pump(
        tester,
        fakes,
        theme: theme,
        locale: locale,
        size: size,
        textScale: scale,
      );
      final l10n = lookupAppLocalizations(Locale(locale));

      await _warn(tester, PermissionFeature.prayerAlerts, turnedOn: true);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text(l10n.permHowTo));
      await tester.tap(find.text(l10n.permHowTo));
      await tester.pumpAndSettle();

      expect(find.byType(PermissionGuideBody), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(
        Directionality.of(tester.element(find.byType(PermissionGuideBody))),
        locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );
    });
  }

  test('every permission’s guide has steps in both languages', () {
    // Each step on its own line, none of them empty.
    for (final locale in ['ar', 'en']) {
      final l10n = lookupAppLocalizations(Locale(locale));
      for (final steps in [
        l10n.guideBackgroundSamsung('x'),
        l10n.guideBackgroundXiaomi('x'),
        l10n.guideBackgroundHuawei('x'),
        l10n.guideBackgroundHonor('x'),
        l10n.guideBackgroundOppo('x'),
        l10n.guideBackgroundOneplus('x'),
        l10n.guideBackgroundVivo('x'),
        l10n.guideBackgroundPixel('x'),
        l10n.guideBackgroundAndroid('x'),
        l10n.guideBackgroundIphone('x'),
        l10n.guideNotificationsAndroid('x'),
        l10n.guideNotificationsXiaomi('x'),
        l10n.guideNotificationsIphone('x'),
        l10n.guideExactAndroid('x'),
        l10n.guideExactSamsung('x'),
        l10n.guideFullScreenAndroid('x'),
        l10n.guideFullScreenXiaomi('x'),
        l10n.guideFullScreenIphone('x'),
        l10n.guideLocationAndroid('x'),
        l10n.guideLocationIphone('x'),
        l10n.guideVolumeAndroid,
        l10n.guideVolumeIphone,
      ]) {
        expect(
          steps.split('\n').every((step) => step.trim().isNotEmpty),
          isTrue,
        );
      }
    }
  });

  Finder action() => find.descendant(
    of: find.byType(AppPrompt),
    matching: find.byType(FilledButton),
  );

  Future<void> comeBack(WidgetTester tester) async {
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  Widget watched(Widget child) => PermissionWatch(
    feature: PermissionFeature.prayerAlarms,
    // Off: the page does not warn by itself here.
    active: false,
    child: child,
  );

  testWidgets('back from putting one thing right, the next one missing is '
      'asked for, each once', (tester) async {
    final fakes = _Fakes()
      ..scheduler.exactAllowed = false
      ..alarms.fillsScreen = false;
    await _pump(tester, fakes, wrap: watched);
    await _warn(tester, PermissionFeature.prayerAlarms, turnedOn: true);
    expect(find.text(ar.permExactTitle), findsOneWidget);

    await tester.tap(action());
    await tester.pumpAndSettle();
    expect(find.byType(AppPrompt), findsNothing);
    // Allowed in the settings, and back.
    fakes.scheduler.exactAllowed = true;
    await comeBack(tester);
    expect(find.text(ar.permFullScreenTitle), findsOneWidget);

    await tester.tap(action());
    await tester.pumpAndSettle();
    expect(fakes.alarms.fillScreenSettingsOpened, 1);
    // Left as it was: not said again in this round.
    await comeBack(tester);
    expect(find.byType(AppPrompt), findsNothing);
  });

  testWidgets('"later" ends the asking', (tester) async {
    final fakes = _Fakes()
      ..scheduler.exactAllowed = false
      ..alarms.fillsScreen = false;
    await _pump(tester, fakes, wrap: watched);
    await _warn(tester, PermissionFeature.prayerAlarms, turnedOn: true);
    await tester.tap(find.text(ar.hintLater));
    await tester.pumpAndSettle();
    await comeBack(tester);
    expect(find.byType(AppPrompt), findsNothing);
  });
}
