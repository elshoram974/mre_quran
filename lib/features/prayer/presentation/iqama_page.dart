import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_group_card.dart';
import '../../../core/widgets/app_inert.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_stepper.dart';
import '../../../core/widgets/app_switch_tile.dart';
import '../../../core/widgets/empty_state.dart';
import '../../permissions/domain/app_permission.dart';
import '../../permissions/presentation/permission_warning.dart';
import '../../permissions/presentation/permission_watch.dart';
import '../../settings/application/digits_provider.dart';
import '../../reminders/presentation/notifications_off_notice.dart';
import '../application/prayer_provider.dart';
import '../data/prayer_activity_platform.dart';
import '../domain/prayer_alerts.dart';
import '../domain/prayer_times.dart';
import 'prayer_labels.dart';

/// The iqama: a notice when each prayer is established («قد قامت الصلاة»),
/// a set time after its adhan that the person puts where their own mosque
/// has it.
class IqamaPage extends ConsumerStatefulWidget {
  /// Creates the page.
  const IqamaPage({super.key});

  @override
  ConsumerState<IqamaPage> createState() => _IqamaPageState();
}

class _IqamaPageState extends ConsumerState<IqamaPage> {
  PrayerResult _result = PrayerResult.ok;

  Future<void> _toggle(bool on) async {
    final result = await ref.read(prayerProvider.notifier).setIqamaReminder(on);
    if (!mounted) return;
    setState(() => _result = result);
    if (!on) return;
    if (result == PrayerResult.locationDenied) {
      await warnLocation(context, ref, retry: () => _toggle(on));
    } else {
      await warnIfMissing(
        context,
        ref,
        PermissionFeature.iqama,
        turnedOn: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(prayerProvider);
    final data = state.value;
    // Drawn at once: until the settings are read, the page is built from the
    // defaults, inert, and comes alive where it stands.
    final inert = data == null;
    final settings = data?.settings ?? const PrayerSettings();
    final notifier = ref.read(prayerProvider.notifier);
    final page = AppPageScaffold(
      title: l10n.iqamaPageTitle,
      loading: inert && !state.hasError,
      body: Builder(
        builder: (context) {
          final padding = pagePadding(context);
          return AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : AppTokens.motionMedium,
            child: state.hasError
                ? EmptyState(
                    key: const ValueKey(#error),
                    icon: Icons.error_outline,
                    title: l10n.prayerLoadError,
                    message: l10n.prayerLoadErrorBody,
                    actionLabel: l10n.retry,
                    onAction: () => ref.invalidate(prayerProvider),
                  )
                : ContentContainer(
                    key: const ValueKey(#page),
                    child: AppInert(
                      inert: inert,
                      child: ListView(
                        padding: padding,
                        children: [
                          AppNotice(l10n.iqamaIntro, icon: Icons.info_outline),
                          const SizedBox(height: 12),
                          // Red and boxed, first: without them the switch
                          // promises what cannot happen.
                          if (settings.iqamaReminder ||
                              _result == PrayerResult.notificationsDenied)
                            const NotificationsOffNotice(),
                          if (_result == PrayerResult.locationDenied) ...[
                            AppNotice(l10n.adhkarLocationDenied, error: true),
                            const SizedBox(height: 12),
                          ],
                          AppGroupCard(
                            children: [
                              AppSwitchTile(
                                value: settings.iqamaReminder,
                                onChanged: _toggle,
                                title: l10n.iqamaSwitch,
                                subtitle: l10n.iqamaSwitchHint,
                                icon: Icons.record_voice_over_outlined,
                              ),
                              if (settings.iqamaReminder)
                                AppSwitchTile(
                                  value: settings.iqamaSound,
                                  onChanged: notifier.setIqamaSound,
                                  title: l10n.iqamaSoundSwitch,
                                  subtitle: l10n.iqamaSoundHint,
                                  icon: Icons.volume_up_outlined,
                                ),
                              // In Android's notification, or an iPhone's Live
                              // Activity.
                              if (settings.iqamaReminder &&
                                  ref.watch(prayerCountdownSupportedProvider))
                                AppSwitchTile(
                                  value: settings.iqamaCountdown,
                                  onChanged: notifier.setIqamaCountdown,
                                  title: l10n.iqamaCountdownSwitch,
                                  subtitle: switch (ref
                                      .watch(prayerActivitySupportProvider)
                                      .value) {
                                    PrayerActivitySupport.enabled =>
                                      l10n.iqamaCountdownHintIos,
                                    PrayerActivitySupport.disabled =>
                                      l10n.prayerActivityOff,
                                    _ => l10n.iqamaCountdownHint,
                                  },
                                  icon: Icons.timer_outlined,
                                ),
                            ],
                          ),
                          if (settings.iqamaReminder) ...[
                            const SizedBox(height: 24),
                            AppSectionHeader(
                              title: l10n.iqamaTimesTitle,
                              subtitle: l10n.iqamaTimesHint,
                            ),
                            _TimesCard(settings: settings),
                            if (settings.iqamaMinutes.isNotEmpty)
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: TextButton.icon(
                                  onPressed: notifier.resetIqamaMinutes,
                                  icon: const Icon(Icons.restart_alt),
                                  label: Text(l10n.iqamaResetAll),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
          );
        },
      ),
    );
    return PermissionWatch(
      feature: PermissionFeature.iqama,
      active: data == null ? null : settings.iqamaReminder,
      child: page,
    );
  }
}

/// The five prayers, each with a switch for its own iqama, the time it comes,
/// and a stepper for the gap after its adhan while it is on.
class _TimesCard extends ConsumerWidget {
  const _TimesCard({required this.settings});

  final PrayerSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final day = ref.watch(prayerDayProvider);
    final digits = ref.watch(digitsFormatterProvider);
    final displayDigits = ref.watch(displayDigitsFormatterProvider);
    final notifier = ref.read(prayerProvider.notifier);
    return AppGroupCard(
      children: [
        for (final prayer in DailyPrayer.values)
          Builder(
            builder: (context) {
              final on = settings.iqamaFor(prayer);
              final minutes = settings.iqamaAfter(prayer);
              final adhan = day?.of(prayer);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppSwitchTile(
                    value: on,
                    onChanged: (value) => notifier.setIqamaFor(prayer, value),
                    title: prayerName(l10n, prayer),
                    subtitle: !on
                        ? l10n.iqamaPrayerOff
                        : adhan == null
                        ? null
                        : prayer.isJumuahOn(adhan)
                        ? l10n.iqamaNoneOnFriday
                        : l10n.iqamaAt(
                            formatPrayerTime(
                              context,
                              adhan.add(Duration(minutes: minutes)),
                              displayDigits,
                            ),
                          ),
                    icon: prayerIcon(prayer),
                  ),
                  if (on)
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        16,
                        0,
                        16,
                        AppTokens.spaceSmall,
                      ),
                      child: AppStepper(
                        label: l10n.iqamaAfterLine(
                          l10n.minutesCount(minutes, digits(minutes)),
                        ),
                        highlighted:
                            minutes !=
                            PrayerSettings.defaultIqamaMinutes[prayer],
                        decreaseLabel: l10n.iqamaEarlierButton,
                        increaseLabel: l10n.iqamaLaterButton,
                        onDecrease: minutes > PrayerSettings.minIqama
                            ? () =>
                                  notifier.setIqamaMinutes(prayer, minutes - 1)
                            : null,
                        onIncrease: minutes < PrayerSettings.maxIqama
                            ? () =>
                                  notifier.setIqamaMinutes(prayer, minutes + 1)
                            : null,
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}
