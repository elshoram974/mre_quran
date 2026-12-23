import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/hints/hints.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/maps/google_storage.dart' show PlaceSource;
import '../../../core/widgets/app_hint_sheet.dart';
import '../../adhan/application/adhan_providers.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/notifications/reminder_scheduler_provider.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/ticking_clock.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_hero_card.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_inert.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/place_name_credit.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../../core/widgets/app_switch_tile.dart';
import '../../../core/widgets/empty_state.dart';
import '../../settings/application/digits_provider.dart';
import '../application/exact_alarms_provider.dart';
import '../application/prayer_provider.dart';
import '../domain/eid.dart';
import '../domain/prayer_alerts.dart';
import '../domain/prayer_times.dart';
import 'location_problem_notice.dart';
import 'moment_passed.dart';
import 'prayer_labels.dart';
import 'prayer_no_place.dart';
import 'second_clock.dart';
import '../../adhan/presentation/adhan_battery_notice.dart';
import '../../permissions/domain/app_permission.dart';
import '../../permissions/presentation/permission_guide_sheet.dart';
import '../../permissions/presentation/permission_how_button.dart';
import '../../permissions/presentation/permission_warning.dart';
import '../../home_widgets/presentation/widget_hint.dart';
import '../../reminders/presentation/notifications_off_notice.dart';

/// Today's prayer times at the person's place, an alert for each prayer, and
/// how the times are worked out.
class PrayerTimesPage extends ConsumerStatefulWidget {
  /// Creates the page.
  const PrayerTimesPage({super.key});

  @override
  ConsumerState<PrayerTimesPage> createState() => _PrayerTimesPageState();
}

class _PrayerTimesPageState extends ConsumerState<PrayerTimesPage> {
  PrayerResult _result = PrayerResult.ok;

  /// Whether the page was in sight at the last look.
  bool _visible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && !_visible) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(_onShown()),
      );
    }
    _visible = visible;
  }

  /// Each time the page comes into sight with a place: the alerts are offered
  /// while none is on (the place may have been set from the qibla or the
  /// mosques), and after that the home-screen widgets.
  Future<void> _onShown() async {
    if (!mounted) return;
    final PrayerState state;
    final HintsState hints;
    try {
      state = await ref.read(prayerProvider.future);
      hints = await ref.read(hintsProvider.future);
    } on Object {
      return;
    }
    if (state.place == null || !mounted) return;
    // Alerts on and the phone not allowing them: said first, once.
    if (state.settings.alerts.isNotEmpty &&
        await warnIfMissing(context, ref, PermissionFeature.prayerAlerts)) {
      return;
    }
    if (!mounted) return;
    if (state.settings.alerts.isEmpty && hints.allows(AppHint.permissions)) {
      final l10n = context.l10n;
      final wanted = await showAppHint(
        context,
        ref,
        hint: AppHint.permissions,
        icon: Icons.notifications_active_outlined,
        title: l10n.hintAlertsTitle,
        body: l10n.hintAlertsBody,
        action: l10n.hintAlertsAction,
        once: true,
      );
      if (wanted && mounted) await _turnAlertsOn();
      return;
    }
    // Offered while none is on the home screen, whatever was tried before.
    await offerWidgets(context, ref);
  }

  bool get _noAlerts =>
      ref.read(prayerProvider).value?.settings.alerts.isEmpty ?? true;

  /// Says, once ever, which permissions are about to be asked for.
  Future<void> _explainPermissions() async {
    final l10n = context.l10n;
    await showAppHint(
      context,
      ref,
      hint: AppHint.permissions,
      icon: Icons.verified_user_outlined,
      title: l10n.hintPermissionsTitle,
      body: l10n.hintPermissionsBody,
      action: l10n.hintPermissionsAction,
      once: true,
    );
  }

  /// Runs [action]. When it turns the first alert on ([enabling]), the
  /// permissions it asks for are said first. What the phone still does not
  /// allow of [feature] is said after.
  Future<void> _run(
    Future<PrayerResult> Function() action, {
    bool enabling = false,
    PermissionFeature feature = PermissionFeature.prayerAlerts,
  }) async {
    final first = enabling && _noAlerts;
    if (first) await _explainPermissions();
    if (!mounted) return;
    final result = await action();
    if (!mounted) return;
    setState(() => _result = result);
    switch (result) {
      case PrayerResult.locationDenied:
        await warnLocation(context, ref, retry: () => _run(action));
      case PrayerResult.notificationsDenied:
        await warnIfMissing(context, ref, feature, turnedOn: true);
      case PrayerResult.ok when first:
        await _followUp();
      case PrayerResult.ok when enabling:
        // One more prayer: said once a session, not at every switch.
        await warnIfMissing(context, ref, feature);
      case PrayerResult.ok:
    }
  }

  /// Reads the phone's location for the first place, with which the alerts
  /// come on: what will be asked is said first.
  Future<void> _locate() async {
    await _explainPermissions();
    if (!mounted) return;
    final result = await ref.read(prayerProvider.notifier).locate();
    if (!mounted) return;
    setState(() => _result = result);
    if (result == PrayerResult.locationDenied) {
      await warnLocation(context, ref, retry: _locate);
    }
    if (result == PrayerResult.ok && _noAlerts) await _turnAlertsOn();
  }

  /// Turns every alert on, asking for the notification permission, and then
  /// what the alerts need besides.
  Future<void> _turnAlertsOn() async {
    final result = await ref.read(prayerProvider.notifier).setAllAlerts(true);
    if (!mounted) return;
    setState(() => _result = result);
    if (result == PrayerResult.ok) await _followUp();
    if (result == PrayerResult.notificationsDenied && mounted) {
      await warnIfMissing(
        context,
        ref,
        PermissionFeature.prayerAlerts,
        turnedOn: true,
      );
    }
  }

  /// Once the alerts are on: exact alarms where the phone needs them allowed,
  /// then the adhan to try, then the widgets.
  Future<void> _followUp() async {
    if (_noAlerts) return;
    final l10n = context.l10n;
    final exact = await ref.read(reminderSchedulerProvider).canScheduleExact();
    if (!mounted) return;
    if (!exact) {
      var how = false;
      final allow = await showAppHint(
        context,
        ref,
        hint: AppHint.exactPrayerTiming,
        icon: Icons.alarm_outlined,
        title: l10n.prayerChannelName,
        body: l10n.prayerExactNote,
        action: l10n.prayerExactAllow,
        secondaryAction: l10n.permHowTo,
        onSecondary: () => how = true,
      );
      if (!mounted) return;
      if (allow) {
        await ref.read(prayerProvider.notifier).allowExactAlarms();
        if (!mounted) return;
        ref.invalidate(exactAlarmsAllowedProvider);
      }
      if (how) {
        await showPermissionGuide(
          context,
          permission: AppPermission.exactAlarms,
        );
        if (!mounted) return;
      }
    } else {
      // Exact alarms are allowed: what is left is the battery.
      await warnIfMissing(
        context,
        ref,
        PermissionFeature.prayerAlerts,
        turnedOn: true,
      );
      if (!mounted) return;
    }
    final tried = await showAppHint(
      context,
      ref,
      hint: AppHint.tryAdhan,
      icon: Icons.volume_up_outlined,
      title: l10n.hintTryAdhanTitle,
      body: l10n.hintTryAdhanBody,
      action: l10n.hintTryAdhanAction,
    );
    if (!mounted) return;
    if (tried) {
      await ref.read(adhanTesterProvider)(l10n);
      // While it plays: the home-screen widgets are the next thing to try.
      await Future<void>.delayed(const Duration(seconds: 6));
      if (!mounted) return;
    }
    // Whether or not the adhan was tried.
    await offerWidgets(context, ref);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(prayerProvider);
    final data = state.value;
    // A tab: the shell draws the bar and the navigation around it.
    final Widget body;
    if (state.hasError) {
      body = EmptyState(
        key: const ValueKey(#error),
        icon: Icons.error_outline,
        title: l10n.prayerLoadError,
        message: l10n.prayerLoadErrorBody,
        actionLabel: l10n.retry,
        onAction: () => ref.invalidate(prayerProvider),
      );
    } else if (data != null && data.place == null) {
      body = ContentContainer(
        key: const ValueKey(#noPlace),
        child: PrayerNoPlace(
          denied: _result == PrayerResult.locationDenied,
          onLocate: () => unawaited(_locate()),
          onChooseMap: () => context.push(AppRoute.prayerLocationPicker.path),
        ),
      );
    } else {
      // Drawn at once: until the choices and the place are read, the five
      // prayers and everything around them are in place with no times,
      // inert, and they come alive where they stand. A rebuild (a language
      // change, say) keeps the times on screen.
      body = ContentContainer(
        key: const ValueKey(#times),
        child: AppInert(
          inert: data == null,
          child: _Content(state: data, result: _result, onRun: _run),
        ),
      );
    }
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppTokens.motionMedium,
      child: body,
    );
  }
}

class _Content extends ConsumerWidget {
  const _Content({
    required this.state,
    required this.result,
    required this.onRun,
  });

  /// The choices and the place; null while they are read, when the page is
  /// drawn with no times and nothing said of the place.
  final PrayerState? state;
  final PrayerResult result;
  final Future<void> Function(
    Future<PrayerResult> Function(), {
    bool enabling,
    PermissionFeature feature,
  })
  onRun;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final formatDisplayDigits = ref.watch(displayDigitsFormatterProvider);
    final day = ref.watch(prayerDayProvider);
    final next = ref.watch(nextPrayerProvider);
    final iqama = ref.watch(iqamaWaitProvider);
    final notifier = ref.read(prayerProvider.notifier);
    final state = this.state;
    final settings = state?.settings ?? const PrayerSettings();
    final method = state?.method;
    final place = state?.place;
    final exact = ref.watch(exactAlarmsAllowedProvider).value ?? true;
    // With the adhan on, a phone without exact alarms plays none at all.
    final adhanOn =
        ref.watch(featuresProvider).has(AppFeature.adhan) &&
        (ref.watch(adhanSettingsProvider).value?.playAdhan ?? false);
    // Kept while the page is open: the battery notice below scrolls out of
    // view, and without this the system was asked again each time it came
    // back, and the notice popped in under the finger.
    ref.listen(adhanBatteryUnrestrictedProvider, (_, _) {});
    final allAlerts = settings.alerts.length == DailyPrayer.values.length;
    // One clock for the countdowns, stopped while the tab is out of sight.
    return SecondClock(
      child: ListView(
        padding: pagePadding(context),
        children: [
          // After the adhan, until the iqama: how long is left to it.
          if (iqama != null) ...[
            _IqamaCard(wait: iqama),
            const SizedBox(height: 12),
          ],
          if (next != null || state == null) _NextCard(next: next),
          const SizedBox(height: 12),
          if (day != null || state == null)
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  _TimeRow(
                    icon: prayerIcon(DailyPrayer.fajr),
                    name: l10n.prayerFajr,
                    time: day == null
                        ? ''
                        : formatPrayerTime(
                            context,
                            day.fajr,
                            formatDisplayDigits,
                          ),
                    alert: settings.alerts.contains(DailyPrayer.fajr),
                    highlighted: next?.prayer == DailyPrayer.fajr,
                    onAlert: (on) => onRun(
                      () => notifier.setAlert(DailyPrayer.fajr, on),
                      enabling: on,
                    ),
                  ),
                  _TimeRow(
                    icon: sunriseIcon,
                    name: l10n.prayerSunrise,
                    time: day == null
                        ? ''
                        : formatPrayerTime(
                            context,
                            day.sunrise,
                            formatDisplayDigits,
                          ),
                    muted: true,
                  ),
                  // On an Eid, its prayer: about when it begins, once the sun
                  // has risen.
                  if (day != null)
                    if (Eid.on(day.sunrise, shift: settings.hijriShift)
                        case final eid?)
                      _TimeRow(
                        icon: eidIcon,
                        name: l10n.eidPrayerName(eidName(l10n, eid)),
                        time: l10n.eidPrayerAbout(
                          formatPrayerTime(
                            context,
                            Eid.prayerTime(day),
                            formatDisplayDigits,
                          ),
                        ),
                      ),
                  for (final prayer in DailyPrayer.values.skip(1))
                    _TimeRow(
                      icon: prayerIcon(prayer),
                      name: day == null
                          ? prayerName(l10n, prayer)
                          : prayerNameOn(l10n, prayer, day.of(prayer)),
                      time: day == null
                          ? ''
                          : formatPrayerTime(
                              context,
                              day.of(prayer),
                              formatDisplayDigits,
                            ),
                      alert: settings.alerts.contains(prayer),
                      highlighted: next?.prayer == prayer,
                      onAlert: (on) => onRun(
                        () => notifier.setAlert(prayer, on),
                        enabling: on,
                      ),
                    ),
                ],
              ),
            ),
          // Where the sun neither rises nor sets the times are those of another
          // latitude: said, so nobody takes them for the place's own.
          if (day != null && day.estimated) ...[
            const SizedBox(height: 12),
            AppNotice(
              l10n.prayerEstimatedNotice(
                formatPrayerDegrees(
                  PrayerDay.polarFallbackLatitude,
                  formatDisplayDigits,
                ),
              ),
              icon: Icons.info_outline,
            ),
          ],
          const SizedBox(height: 12),
          // Right under the times, what would stop their alerts.
          if (settings.alerts.isNotEmpty ||
              settings.adhkarReminder ||
              result == PrayerResult.notificationsDenied)
            const NotificationsOffNotice(),
          if (settings.alerts.isNotEmpty && !exact) ...[
            // Red and boxed: without it the alerts come late, and the adhan
            // not at all.
            AppNotice(
              adhanOn ? l10n.adhanExactNote : l10n.prayerExactNote,
              important: true,
              action: Wrap(
                spacing: AppTokens.spaceSmall,
                runSpacing: AppTokens.spaceSmall,
                children: [
                  FilledButton(
                    onPressed: () async {
                      await notifier.allowExactAlarms();
                      ref.invalidate(exactAlarmsAllowedProvider);
                    },
                    child: Text(l10n.prayerExactAllow),
                  ),
                  const PermissionHowButton(AppPermission.exactAlarms),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          // The same times for the whole month, right under today's.
          AppTileCard(
            icon: Icons.calendar_month_outlined,
            title: l10n.prayerCalendarTitle,
            subtitle: l10n.prayerCalendarTileSubtitle,
            onTap: () => context.push(AppRoute.prayerCalendar.path),
          ),
          const SizedBox(height: 12),
          AppTileCard(
            icon: Icons.tune,
            title: l10n.prayerTuningTitle,
            subtitle: l10n.prayerTuningTileSubtitle,
            onTap: () => context.push(AppRoute.prayerTuning.path),
          ),
          const SizedBox(height: 12),
          AppTileCard(
            icon: Icons.explore_outlined,
            title: l10n.qiblaTitle,
            subtitle: l10n.qiblaTileSubtitle,
            onTap: () => context.push(AppRoute.qibla.path),
          ),
          const SizedBox(height: 12),
          AppTileCard(
            icon: Icons.volume_up_outlined,
            title: l10n.adhanTitle,
            subtitle: l10n.adhanTileSubtitle,
            onTap: () => context.push(AppRoute.adhan.path),
          ),
          const SizedBox(height: 12),
          AppTileCard(
            icon: Icons.record_voice_over_outlined,
            title: l10n.iqamaPageTitle,
            subtitle: l10n.iqamaTileSubtitle,
            onTap: () => context.push(AppRoute.iqama.path),
          ),
          const SizedBox(height: 12),
          AppTileCard(
            icon: Icons.alarm,
            title: l10n.alarmsTitle,
            subtitle: l10n.alarmsTileSubtitle,
            onTap: () => context.push(AppRoute.prayerAlarms.path),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSwitchTile(
                  value: allAlerts,
                  onChanged: (on) =>
                      onRun(() => notifier.setAllAlerts(on), enabling: on),
                  title: l10n.prayerAlertsAll,
                  subtitle: l10n.prayerAlertsHint,
                  icon: Icons.notifications_active_outlined,
                ),
                // The adhan plays at the prayers that alert: battery saving
                // must not hold it back.
                if (settings.alerts.isNotEmpty)
                  const Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
                    child: AdhanBatteryNotice(),
                  ),
                // The reminder before a prayer comes with its alert.
                if (settings.alerts.isNotEmpty) ...[
                  AppSwitchTile(
                    value: settings.beforeReminder,
                    onChanged: notifier.setBeforeReminder,
                    title: l10n.prayerSoonSwitch,
                    subtitle: l10n.prayerSoonHint,
                    icon: Icons.alarm_outlined,
                  ),
                  if (settings.beforeReminder)
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        16,
                        0,
                        16,
                        8,
                      ),
                      child: AppSelectField<int>(
                        label: l10n.prayerSoonMinutes,
                        value: settings.beforeMinutes,
                        options: [
                          for (final minutes in PrayerSettings.beforeChoices)
                            AppSelectOption(
                              value: minutes,
                              label: l10n.minutesCount(
                                minutes,
                                ref.watch(digitsFormatterProvider)(minutes),
                              ),
                            ),
                        ],
                        onChanged: notifier.setBeforeMinutes,
                      ),
                    ),
                  if (settings.beforeReminder)
                    AppSwitchTile(
                      value: settings.beforeSound,
                      onChanged: notifier.setBeforeSound,
                      title: l10n.prayerSoonSoundSwitch,
                      subtitle: l10n.prayerSoonSoundHint,
                      icon: Icons.volume_up_outlined,
                    ),
                  // Android counts down in the notification itself.
                  if (settings.beforeReminder &&
                      ref.watch(prayerCountdownSupportedProvider))
                    AppSwitchTile(
                      value: settings.beforeCountdown,
                      onChanged: notifier.setBeforeCountdown,
                      title: l10n.prayerSoonCountdownSwitch,
                      subtitle: l10n.prayerSoonCountdownHint,
                      icon: Icons.timer_outlined,
                    ),
                ],
                // A hadith about the prayer comes with each that alerts.
                if (settings.alerts.isNotEmpty &&
                    ref.watch(featuresProvider).has(AppFeature.prayerHadith))
                  AppSwitchTile(
                    value: settings.hadithReminder,
                    onChanged: (on) async {
                      await notifier.setHadithReminder(on);
                      if (on && context.mounted) {
                        await warnIfMissing(
                          context,
                          ref,
                          PermissionFeature.hadith,
                          turnedOn: true,
                        );
                      }
                    },
                    title: l10n.prayerHadithSwitch,
                    subtitle: l10n.prayerHadithHint,
                    icon: Icons.menu_book_outlined,
                  ),
                AppSwitchTile(
                  value: settings.adhkarReminder,
                  onChanged: (on) => onRun(
                    () => notifier.setAdhkarReminder(on),
                    feature: PermissionFeature.reminders,
                  ),
                  title: l10n.adhkarPrayerSwitch,
                  icon: Icons.mosque_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppSelectField<String>(
            label: l10n.adhkarPrayerMethod,
            value: settings.method?.name ?? _auto,
            options: [
              AppSelectOption(
                value: _auto,
                label: l10n.prayerMethodAuto,
                subtitle: place == null
                    ? null
                    : l10n.prayerMethodAutoWith(
                        prayerMethodLabel(l10n, PrayerMethod.forPlace(place)),
                      ),
              ),
              for (final item in PrayerMethod.values)
                AppSelectOption(
                  value: item.name,
                  label: prayerMethodLabel(l10n, item),
                ),
            ],
            onChanged: (value) =>
                notifier.setMethod(PrayerMethod.tryParse(value)),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
            child: Text(
              method == null
                  ? ''
                  : settings.method == null
                  ? l10n.prayerMethodAutoWith(prayerMethodLabel(l10n, method))
                  : prayerMethodLabel(l10n, method),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 16),
          // The button drops under the place when both do not fit beside
          // each other (large text, a long name, "Finding your location…").
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppTokens.spaceSmall,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    // What the place is called, once it is known; the numbers
                    // only until then.
                    place == null
                        ? ''
                        : place.name != null
                        ? l10n.prayerPlaceNamed(place.name!)
                        : l10n.prayerPlaceLine(
                            formatPrayerCoordinate(
                              place.latitude,
                              formatDisplayDigits,
                            ),
                            formatPrayerCoordinate(
                              place.longitude,
                              formatDisplayDigits,
                            ),
                          ),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  // A name Google gave is shown with Google's name (D-184).
                  if (place?.nameSource == PlaceSource.google)
                    const PlaceNameCredit(),
                ],
              ),
              _LocateButton(onLocate: () => onRun(notifier.locate)),
            ],
          ),
          const SizedBox(height: 8),
          AppTileCard(
            icon: Icons.map_outlined,
            title: l10n.prayerChooseMap,
            subtitle: l10n.prayerChooseMapHint,
            onTap: () => context.push(AppRoute.prayerLocationPicker.path),
          ),
          // A refused notification permission is said under the times.
          if (result == PrayerResult.locationDenied)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: LocationProblemNotice(fallback: l10n.adhkarLocationDenied),
            ),
        ],
      ),
    );
  }

  static const String _auto = 'auto';
}

/// Reads the device's place again; while it does, it says so and cannot be
/// pressed a second time.
class _LocateButton extends ConsumerWidget {
  const _LocateButton({required this.onLocate});

  final VoidCallback onLocate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locating = ref.watch(prayerLocatingProvider);
    return TextButton.icon(
      onPressed: locating ? null : onLocate,
      icon: locating
          ? const LocatingIndicator()
          : const Icon(Icons.my_location_outlined, size: 20),
      label: Text(locating ? l10n.prayerLocating : l10n.prayerUpdateLocation),
    );
  }
}

class _NextCard extends ConsumerWidget {
  const _NextCard({required this.next});

  /// The next prayer; null while it is not known, when the card keeps its
  /// lines and says only what it is.
  final NextPrayer? next;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final digits = ref.watch(digitsFormatterProvider);
    final formatDisplayDigits = ref.watch(displayDigitsFormatterProvider);
    final marks = ref.watch(dayMarksProvider);
    // While Fajr's time runs, sunrise leads the card and the next prayer
    // takes its line under it.
    final sunrise = marks?.sunrise;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final next = this.next;
    final to = sunrise ?? next?.at;
    final what = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppIconBadge(
              sunrise != null
                  ? sunriseIcon
                  : next == null
                  ? Icons.mosque_outlined
                  : prayerIcon(next.prayer),
              size: AppIconBadgeSize.small,
              emphasized: true,
            ),
            const SizedBox(width: AppTokens.spaceMedium),
            Flexible(
              child: Text(
                sunrise != null ? l10n.prayerFajrEnds : l10n.prayerNext,
                style: text.labelLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.spaceMedium),
        Text(
          sunrise != null
              ? l10n.prayerSunrise
              : next == null
              ? ''
              : prayerNameOn(l10n, next.prayer, next.at),
          style: text.headlineMedium,
        ),
        const SizedBox(height: 2),
        Text(
          to == null ? '' : formatPrayerTime(context, to, formatDisplayDigits),
          style: text.bodyMedium,
        ),
      ],
    );
    // The time left, to the second, large, in the card's empty side.
    Widget count(bool stacked) => Column(
      crossAxisAlignment: stacked
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        if (to == null)
          Text(
            '',
            style: text.displaySmall?.copyWith(fontWeight: FontWeight.w700),
          )
        else
          _Countdown(
            to: to,
            digits: digits,
            format: (clock) => clock,
            style: text.displaySmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        Text(l10n.prayerTimeLeft, style: text.labelMedium),
      ],
    );
    return AppHeroCard(
      watermark: Icons.mosque_outlined,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // The count goes beside the name, in the card's empty side, when it
          // fits there and leaves the name its room; under it otherwise (large
          // text, a narrow card).
          final painter = TextPainter(
            text: TextSpan(
              text: '${digits(88)}:${digits(88)}:${digits(88)}',
              style: text.displaySmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
          )..layout();
          final countWidth = painter.width;
          painter.dispose();
          final stacked =
              scale >= AppTokens.stackTextScale ||
              constraints.maxWidth - countWidth - AppTokens.spaceMedium <
                  _nameRoom;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (stacked) ...[
                what,
                const SizedBox(height: AppTokens.spaceSmall),
                count(true),
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(child: what),
                    const SizedBox(width: AppTokens.spaceMedium),
                    count(false),
                  ],
                ),
              // What the app knows besides the prayers, for this hour: what no
              // widget or notice shows.
              if (marks != null && !marks.isEmpty)
                _Marks(marks: marks, next: next),
            ],
          );
        },
      ),
    );
  }

  /// The least room the prayer's name keeps beside the count.
  static const double _nameRoom = 140;
}

/// The iqama being waited for: its prayer, the time left to it to the second,
/// and when it comes. Shown from the adhan until the iqama.
class _IqamaCard extends ConsumerWidget {
  const _IqamaCard({required this.wait});

  final IqamaWait wait;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final digits = ref.watch(digitsFormatterProvider);
    final formatDisplayDigits = ref.watch(displayDigitsFormatterProvider);
    return AppHeroCard(
      watermark: Icons.record_voice_over_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppIconBadge(
                Icons.record_voice_over_outlined,
                size: AppIconBadgeSize.small,
                emphasized: true,
              ),
              const SizedBox(width: AppTokens.spaceMedium),
              Expanded(
                child: Text(l10n.iqamaCardLabel, style: text.labelLarge),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          Text(
            prayerNameOn(l10n, wait.prayer, wait.adhan),
            style: text.headlineMedium,
          ),
          const SizedBox(height: 4),
          _Countdown(
            to: wait.at,
            digits: digits,
            format: l10n.iqamaIn,
            style: text.titleMedium,
          ),
          const SizedBox(height: 2),
          Text(
            l10n.iqamaCardWhen(
              formatPrayerTime(context, wait.at, formatDisplayDigits),
            ),
            style: text.bodyMedium,
          ),
        ],
      ),
    );
  }
}

/// The day's other moments under the next prayer, below a rule. The rule,
/// each icon and its words come and go together: with no moment left to name,
/// nothing of them is drawn.
class _Marks extends ConsumerWidget {
  const _Marks({required this.marks, required this.next});

  final DayMarks marks;

  /// The next prayer, named here while sunrise leads the card.
  final NextPrayer? next;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    SecondClock.watch(context);
    final l10n = context.l10n;
    final now = ref.read(clockProvider)();
    final style = Theme.of(context).textTheme.bodyMedium;
    final display = ref.watch(displayDigitsFormatterProvider);
    final digits = ref.watch(digitsFormatterProvider);

    // A moment gone by says when it was, if it has words for that; the next
    // prayer's line has none. Worked out on each tick, so a clock moved back counts
    // down again.
    Widget? row(
      IconData icon,
      DateTime? at,
      String Function(String left, String time) coming, [
      String Function(String time)? passed,
    ]) {
      if (at == null) return null;
      final gone = at.isBefore(now);
      if (gone && passed == null) return null;
      final time = formatPrayerTime(context, at, display);
      return Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: 2),
        child: Row(
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: AppTokens.spaceSmall),
            Expanded(
              child: gone
                  ? Text(passed!(time), style: style)
                  : _Countdown(
                      to: at,
                      digits: digits,
                      format: (clock) => coming(clock, time),
                      style: style,
                    ),
            ),
          ],
        ),
      );
    }

    final next = marks.sunrise == null ? null : this.next;
    final rows = [
      if (next != null)
        ?row(
          prayerIcon(next.prayer),
          next.at,
          (left, time) => l10n.prayerThenIn(
            prayerNameOn(l10n, next.prayer, next.at),
            left,
            time,
          ),
        ),
      ?row(
        Icons.bedtime_outlined,
        marks.midnight,
        l10n.prayerMidnightIn,
        l10n.prayerMidnightPassed,
      ),
      ?row(
        Icons.nights_stay_outlined,
        marks.lastThird,
        l10n.prayerLastThirdIn,
        l10n.prayerLastThirdBegun,
      ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppTokens.spaceMedium),
        const Divider(height: 1),
        const SizedBox(height: AppTokens.spaceSmall),
        ...rows,
      ],
    );
  }
}

/// The time left until [to], to the second: `بعد ٢:٠٥:٠٩`, worded by
/// [format]. It follows the page's [SecondClock], so it ticks only while it
/// can be seen.
class _Countdown extends ConsumerWidget {
  const _Countdown({
    required this.to,
    required this.digits,
    required this.format,
    this.style,
  });

  final DateTime to;
  final String Function(int) digits;
  final String Function(String) format;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    SecondClock.watch(context);
    refreshWhenPassed(context, ref, to);
    final left = to.difference(ref.read(clockProvider)());
    final seconds = left.isNegative ? 0 : left.inSeconds;
    String two(int value) => '${digits(value ~/ 10)}${digits(value % 10)}';
    final hours = seconds ~/ 3600;
    final clock = [
      if (hours > 0) digits(hours),
      two(seconds % 3600 ~/ 60),
      two(seconds % 60),
    ].join(':');
    return Text(
      format(clock),
      // Digits keep their width, so the line does not shake each second.
      style: style?.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.icon,
    required this.name,
    required this.time,
    this.alert = false,
    this.highlighted = false,
    this.muted = false,
    this.onAlert,
  });

  final IconData icon;
  final String name;
  final String time;
  final bool alert;
  final bool highlighted;
  final bool muted;
  final ValueChanged<bool>? onAlert;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final color = muted
        ? scheme.onSurfaceVariant
        : highlighted
        ? scheme.onPrimaryContainer
        : scheme.onSurface;
    final style = theme.textTheme.titleMedium?.copyWith(color: color);
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppTokens.motionMedium,
      margin: const EdgeInsetsDirectional.symmetric(
        horizontal: AppTokens.spaceSmall,
        vertical: 2,
      ),
      padding: const EdgeInsetsDirectional.only(
        start: AppTokens.spaceMedium,
        end: 4,
      ),
      constraints: const BoxConstraints(minHeight: AppTokens.minTarget),
      decoration: BoxDecoration(
        color: highlighted ? scheme.primaryContainer : null,
        borderRadius: BorderRadius.circular(AppTokens.radiusField),
      ),
      child: Row(
        children: [
          AppIconBadge(
            icon,
            size: AppIconBadgeSize.small,
            emphasized: highlighted,
          ),
          const SizedBox(width: AppTokens.spaceMedium),
          // A Wrap so the time drops under the name when large text leaves no
          // room beside it.
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                vertical: AppTokens.spaceSmall,
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppTokens.spaceMedium,
                children: [
                  Text(name, style: style),
                  Text(time, style: style),
                ],
              ),
            ),
          ),
          if (onAlert != null)
            IconButton(
              // Each bell says whose alert it is, not only whether it is on.
              tooltip: alert
                  ? l10n.prayerAlertOnFor(name)
                  : l10n.prayerAlertOffFor(name),
              isSelected: alert,
              icon: const Icon(Icons.notifications_none_outlined),
              selectedIcon: Icon(
                Icons.notifications_active,
                color: scheme.primary,
              ),
              onPressed: () => onAlert!(!alert),
            )
          else
            const SizedBox(width: AppTokens.minTarget),
        ],
      ),
    );
  }
}
