import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/widgets/app_directional_icon.dart';
import '../../../core/widgets/app_fold_switch_tile.dart';
import '../../../core/widgets/app_group_card.dart';
import '../../../core/widgets/app_inert.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_time_picker.dart';
import '../../adhkar/application/adhkar_providers.dart';
import '../../adhkar/application/reminders_provider.dart';
import '../../adhkar/application/weekly_reminders_provider.dart';
import '../../adhkar/domain/adhkar_collection.dart';
import '../../adhkar/domain/adhkar_reminder_plan.dart';
import '../../adhkar/domain/reminder_setting.dart';
import '../../adhkar/domain/weekly_reminder.dart';
import '../../fasting/presentation/fasting_reminders_section.dart';
import '../../permissions/domain/app_permission.dart';
import '../../permissions/presentation/permission_warning.dart';
import '../../permissions/presentation/permission_watch.dart';
import '../../prayer/application/prayer_provider.dart';
import '../../prayer/domain/prayer_alerts.dart';
import '../../prayer/domain/prayer_times.dart';
import '../../settings/application/digits_provider.dart';
import '../application/active_reminders_provider.dart';
import '../application/custom_reminders_provider.dart';
import 'after_prayer_adhkar_setting.dart';
import 'my_reminders_section.dart';
import 'reminder_labels.dart';
import 'reminder_time_row.dart';
import 'notifications_off_notice.dart';
import 'reminder_timing_editor.dart';

/// Why a switch stayed off.
enum _Notice { notifications, location }

/// Every reminder in one place: the ones the person made, the adhkar's, the
/// weekly ones, the sunnah fasts', and the one after each prayer.
class RemindersPage extends ConsumerStatefulWidget {
  /// Creates the page.
  const RemindersPage({super.key});

  @override
  ConsumerState<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends ConsumerState<RemindersPage> {
  _Notice? _notice;

  /// The reminders whose settings are open. None when the page opens.
  final Set<String> _open = {};

  static const String _afterPrayer = 'after-prayer';

  void _expand(String id, bool expanded) =>
      setState(() => expanded ? _open.add(id) : _open.remove(id));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Left for another tab: it comes back folded.
    if (!TickerMode.valuesOf(context).enabled) _open.clear();
  }

  /// A switch stayed off for want of notifications: said under the title,
  /// and in a dialog with the way to allow them.
  void _denied() {
    setState(() => _notice = _Notice.notifications);
    unawaited(
      warnIfMissing(context, ref, PermissionFeature.reminders, turnedOn: true),
    );
  }

  Future<void> _toggle(AdhkarCollection collection, bool enabled) async {
    final result = await ref
        .read(remindersProvider.notifier)
        .setEnabled(collection, enabled);
    if (!mounted) return;
    if (result == ReminderToggleResult.permissionDenied) return _denied();
    _notice = null;
    _expand(collection.id, enabled);
  }

  Future<void> _togglePrayer(bool enabled) async {
    final result = await ref
        .read(prayerProvider.notifier)
        .setAdhkarReminder(enabled);
    if (!mounted) return;
    if (result == PrayerResult.notificationsDenied) return _denied();
    final location = result == PrayerResult.locationDenied;
    _notice = location ? _Notice.location : null;
    _expand(_afterPrayer, enabled && !location);
    if (location) {
      await warnLocation(context, ref, retry: () => _togglePrayer(enabled));
    }
  }

  Future<void> _toggleWeekly(WeeklyReminder reminder, bool enabled) async {
    final result = await ref
        .read(weeklyRemindersProvider.notifier)
        .setEnabled(reminder, enabled);
    if (!mounted) return;
    if (result == ReminderToggleResult.permissionDenied) return _denied();
    _notice = null;
    _expand(reminder.id, enabled);
  }

  Future<void> _pickTime(int current, Future<void> Function(int) save) async {
    final picked = await AppTimePicker.show(
      context: context,
      initialMinutes: current,
    );
    if (picked != null) await save(picked);
  }

  /// Opens the form for [id] (a new reminder when null) and hears how saving
  /// went.
  Future<void> _edit(String? id) async {
    final result = await context.push<ReminderSaveResult>(
      AppRoute.reminderEditPath(id),
    );
    if (!mounted) return;
    if (result == ReminderSaveResult.permissionDenied) _denied();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final locale = Localizations.localeOf(context).toString();
    final catalog = ref.watch(adhkarCatalogProvider).value;
    // Drawn at once from the defaults, inert until the reminders kept are
    // read, so no switch acts on a state that is not the person's.
    final waiting = [
      ref.watch(remindersProvider),
      ref.watch(weeklyRemindersProvider),
      ref.watch(prayerProvider),
    ].any((state) => !state.hasValue && !state.hasError);
    final settings =
        ref.watch(remindersProvider).value ?? const <String, ReminderSetting>{};
    final digits = ref.watch(digitsFormatterProvider);
    final displayDigits = ref.watch(displayDigitsFormatterProvider);
    final prayer =
        ref.watch(prayerProvider).value ??
        const PrayerState(settings: PrayerSettings());
    final weeklySettings =
        ref.watch(weeklyRemindersProvider).value ??
        const <String, ReminderSetting>{};
    final weekly =
        ref.watch(weeklyReminderCatalogProvider).value ??
        const <WeeklyReminder>[];
    final collections = [
      for (final collection
          in catalog?.collections ?? const <AdhkarCollection>[])
        if (settings.containsKey(collection.id)) collection,
    ];

    // Some reminders are on from the start. Where the phone lets none show,
    // that is said here, where the person came for them, with the button that
    // allows them: opening the page asks for nothing.
    final someOn = !waiting && ref.watch(activeReminderCountProvider) > 0;

    final features = ref.watch(featuresProvider);
    Widget timeRow(int minutes, Future<void> Function(int) save) =>
        ReminderTimeRow(
          time: formatReminderTime(context, minutes, displayDigits),
          onTap: () => _pickTime(minutes, save),
        );

    final page = AppPageScaffold(
      title: l10n.adhkarReminders,
      loading: waiting,
      body: ContentContainer(
        child: AppInert(
          inert: waiting,
          child: ListView(
            padding: pagePadding(context),
            children: [
              // First: reminders that are on cannot reach the person without
              // it.
              if (someOn || _notice == _Notice.notifications)
                const NotificationsOffNotice(),
              MyRemindersSection(
                onAdd: () => _edit(null),
                onEdit: (reminder) => _edit(reminder.id),
                onPermissionDenied: _denied,
              ),
              if (collections.isNotEmpty &&
                  features.any(const [AppFeature.adhkar, AppFeature.duas])) ...[
                const SizedBox(height: 24),
                AppSectionHeader(title: l10n.remindersAdhkarSection),
                AppGroupCard(
                  children: [
                    for (final collection in collections) ...[
                      AppFoldSwitchTile(
                        expanded: _open.contains(collection.id),
                        onExpand: (open) => _expand(collection.id, open),
                        value: settings[collection.id]!.enabled,
                        onChanged: (value) => _toggle(collection, value),
                        title: collection.title(language),
                        subtitle: adhkarReminderTiming(
                          context,
                          settings[collection.id]!,
                          digits,
                          displayDigits,
                        ),
                        icon: Icons.notifications_outlined,
                        children: [
                          ReminderTimingEditor(
                            prayer: settings[collection.id]!.prayer,
                            offset: settings[collection.id]!.offset,
                            fallback:
                                AdhkarReminderDefaults.of(collection.id) ??
                                (prayer: DailyPrayer.fajr, offset: 0),
                            formatNumber: digits,
                            onPrayer: (prayer, offset) => ref
                                .read(remindersProvider.notifier)
                                .setAfterPrayer(collection, prayer, offset),
                            onFixed: () => ref
                                .read(remindersProvider.notifier)
                                .setTime(
                                  collection,
                                  settings[collection.id]!.minutes,
                                ),
                            fixed: ReminderTimeRow(
                              time: formatReminderTime(
                                context,
                                settings[collection.id]!.minutes,
                                displayDigits,
                              ),
                              onTap: () => _pickTime(
                                settings[collection.id]!.minutes,
                                (picked) => ref
                                    .read(remindersProvider.notifier)
                                    .setTime(collection, picked),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ],
              if (weekly.isNotEmpty) ...[
                const SizedBox(height: 24),
                AppSectionHeader(title: l10n.weeklyReminders),
                AppGroupCard(
                  children: [
                    for (final reminder in weekly)
                      if (weeklySettings[reminder.id] case final setting?) ...[
                        AppFoldSwitchTile(
                          expanded: _open.contains(reminder.id),
                          onExpand: (open) => _expand(reminder.id, open),
                          value: setting.enabled,
                          onChanged: (value) => _toggleWeekly(reminder, value),
                          title: reminder.title(language),
                          subtitle: l10n.weeklyReminderWhen(
                            DateFormat.EEEE(locale)
                                .format(DateTime(2024, 1, reminder.weekday)),
                            formatReminderTime(
                              context,
                              setting.minutes,
                              displayDigits,
                            ),
                          ),
                          icon: Icons.event_repeat_outlined,
                          children: [
                            timeRow(
                              setting.minutes,
                              (picked) => ref
                                  .read(weeklyRemindersProvider.notifier)
                                  .setTime(reminder, picked),
                            ),
                          ],
                        ),
                      ],
                  ],
                ),
              ],
              if (features.has(AppFeature.fastingReminders)) ...[
                const SizedBox(height: 24),
                FastingRemindersSection(
                  formatTime: (minutes) =>
                      formatReminderTime(context, minutes, displayDigits),
                  onPermissionDenied: _denied,
                  open: _open,
                  onExpand: _expand,
                ),
              ],
              const SizedBox(height: 24),
              AppSectionHeader(title: l10n.adhkarPrayerSection),
              AppGroupCard(
                children: [
                  AppFoldSwitchTile(
                    expanded: _open.contains(_afterPrayer),
                    onExpand: (open) => _expand(_afterPrayer, open),
                    value: prayer.settings.adhkarReminder,
                    onChanged: _togglePrayer,
                    title: l10n.adhkarPrayerSwitch,
                    subtitle: l10n.adhkarPrayerSwitchHint,
                    icon: Icons.mosque_outlined,
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          16,
                          8,
                          16,
                          12,
                        ),
                        child: AfterPrayerAdhkarSetting(
                          afterMinutes: prayer.settings.afterMinutes,
                          settings: prayer.settings,
                          digits: digits,
                          onChanged: (value) => ref
                              .read(prayerProvider.notifier)
                              .setAfterMinutes(value),
                        ),
                      ),
                    ],
                  ),
                  ListTile(
                    leading: const Icon(Icons.access_time_rounded),
                    title: Text(l10n.prayerTimesTitle),
                    trailing: const AppForwardChevron(),
                    onTap: () => context.go(AppRoute.prayerTimes.path),
                  ),
                ],
              ),
              if (_notice == _Notice.location)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: AppNotice(l10n.adhkarLocationDenied, error: true),
                ),
            ],
          ),
        ),
      ),
    );
    return PermissionWatch(
      feature: PermissionFeature.reminders,
      active: waiting ? null : someOn,
      child: page,
    );
  }
}
