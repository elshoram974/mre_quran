import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/ticking_clock.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_group_card.dart';
import '../../../core/widgets/app_inert.dart';
import '../../../core/widgets/app_label_value_row.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/place_name_credit.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/app_stepper.dart';
import '../../../core/widgets/app_tag.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/digits_provider.dart';
import '../application/prayer_provider.dart';
import '../domain/hijri_date.dart';
import '../domain/prayer_alerts.dart';
import '../domain/prayer_times.dart';
import '../domain/prayer_tuning.dart';
import 'elevation_sheet.dart';
import 'prayer_labels.dart';
import 'prayer_step_row.dart';

/// Where the person moves the times away from the calculation, because the
/// calculation is not always the truth where they are: some minutes for each
/// prayer, summer time, the height above sea level, and the Hijri date.
class PrayerTuningPage extends ConsumerWidget {
  /// Creates the page.
  const PrayerTuningPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(prayerProvider);
    final data = state.value;
    // Drawn at once: until the choices and the place are read, the page is
    // built from the defaults with nothing said of the place, inert, and it
    // comes alive where it stands.
    final inert = data == null;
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
      body = Builder(
        key: const ValueKey(#noPlace),
        builder: (context) => ContentContainer(
          child: ListView(
            padding: pagePadding(context),
            children: [
              AppNotice(
                l10n.prayerTuningNeedsPlace,
                important: true,
                action: TextButton(
                  onPressed: () =>
                      context.push(AppRoute.prayerLocationPicker.path),
                  child: Text(l10n.prayerChooseMap),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      final settings = data?.settings ?? const PrayerSettings();
      body = Builder(
        key: const ValueKey(#page),
        builder: (context) => ContentContainer(
          child: AppInert(
            inert: inert,
            child: ListView(
              padding: pagePadding(context),
              children: [
                _ElevationSection(state: data),
                const SizedBox(height: 24),
                _SummaryCard(state: data),
                const SizedBox(height: 24),
                _OffsetsSection(state: data),
                const SizedBox(height: 24),
                _DaylightSection(settings: settings),
                const SizedBox(height: 24),
                _HijriSection(shift: settings.hijriShift),
                // One quiet line says who gave the place's name (D-225).
                if (data?.place case final place? when place.name != null)
                  PlaceNameCredit(source: place.nameSource),
              ],
            ),
          ),
        ),
      );
    }
    return AppPageScaffold(
      title: l10n.prayerTuningTitle,
      loading: inert && !state.hasError,
      body: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppTokens.motionMedium,
        child: body,
      ),
    );
  }
}

/// What the times are of, and what the person changed from the calculation,
/// so it is plain where they stand.
class _SummaryCard extends ConsumerWidget {
  const _SummaryCard({required this.state});

  /// The choices and the place; null while they are read, when the card
  /// keeps its lines and says nothing.
  final PrayerState? state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final state = this.state;
    if (state == null) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Text('', style: theme.textTheme.bodyMedium),
          ],
        ),
      );
    }
    final digits = ref.watch(digitsFormatterProvider);
    final displayDigits = ref.watch(displayDigitsFormatterProvider);
    final place = state.place!;
    final settings = state.settings;
    final tuning = state.tuning;
    String minutes(int value) => l10n.minutesCount(value, digits(value));
    final changes = [
      for (final prayer in DailyPrayer.values)
        if (tuning.offsetOf(prayer) != 0)
          l10n.prayerTuningChipOffset(
            prayerName(l10n, prayer),
            tuning.offsetOf(prayer) < 0
                ? l10n.prayerTuningEarlier(minutes(-tuning.offsetOf(prayer)))
                : l10n.prayerTuningLater(minutes(tuning.offsetOf(prayer))),
          ),
      if (tuning.daylight != DaylightSaving.automatic)
        l10n.prayerTuningChipDaylight(
          tuning.daylight == DaylightSaving.summer
              ? l10n.prayerTuningDaylightSummer
              : l10n.prayerTuningDaylightWinter,
        ),
      // Counting a height at all is a change from the calculation.
      if (settings.elevationSource != ElevationSource.off &&
          tuning.elevation > 0)
        l10n.prayerTuningChipElevation(
          l10n.metersCount(digits(tuning.elevation)),
        ),
      if (settings.hijriShift != 0)
        l10n.prayerTuningChipHijri(
          _HijriSection.label(l10n, settings.hijriShift),
        ),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.prayerTuningSummaryPlace(
              place.name ??
                  '${formatPrayerCoordinate(place.latitude, displayDigits)}, '
                      '${formatPrayerCoordinate(place.longitude, displayDigits)}',
              prayerMethodLabel(l10n, state.method!),
            ),
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          if (changes.isEmpty)
            Text(
              l10n.prayerTuningSummaryNone,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else ...[
            Text(
              l10n.prayerTuningSummaryChanged,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final change in changes) AppTag(change)],
            ),
          ],
        ],
      ),
    );
  }
}

/// Minutes added to each prayer, with the time that results.
class _OffsetsSection extends ConsumerWidget {
  const _OffsetsSection({required this.state});

  /// The choices and the place; null while they are read, when the rows
  /// show no times.
  final PrayerState? state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final displayDigits = ref.watch(displayDigitsFormatterProvider);
    final notifier = ref.read(prayerProvider.notifier);
    final state = this.state;
    final day = state == null ? null : ref.watch(prayerDayProvider);
    final offsets = state?.settings.offsets ?? const <DailyPrayer, int>{};
    // The times as calculated, to say what they were before the changes.
    final plain = state == null
        ? null
        : PrayerDay.compute(
            state.place!,
            state.method!,
            ref.watch(clockProvider)(),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(
          title: l10n.prayerTuningOffsetsTitle,
          subtitle: l10n.prayerTuningOffsetsHint,
        ),
        AppGroupCard(
          children: [
            for (final prayer in DailyPrayer.values)
              _OffsetRow(
                prayer: prayer,
                time: day == null
                    ? null
                    : formatPrayerTime(context, day.of(prayer), displayDigits),
                // Said only when the time is not the calculated one.
                calculated:
                    day == null ||
                        plain == null ||
                        day.of(prayer) == plain.of(prayer)
                    ? null
                    : l10n.prayerTuningCalculated(
                        formatPrayerTime(
                          context,
                          plain.of(prayer),
                          displayDigits,
                        ),
                      ),
                minutes: offsets[prayer] ?? 0,
                digits: digits,
                onChanged: (minutes) => notifier.setOffset(prayer, minutes),
              ),
          ],
        ),
        if (offsets.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: notifier.resetOffsets,
              icon: const Icon(Icons.restart_alt),
              label: Text(l10n.prayerTuningResetAll),
            ),
          ),
      ],
    );
  }
}

class _OffsetRow extends StatelessWidget {
  const _OffsetRow({
    required this.prayer,
    required this.time,
    required this.calculated,
    required this.minutes,
    required this.digits,
    required this.onChanged,
  });

  final DailyPrayer prayer;
  final String? time;
  final String? calculated;
  final int minutes;
  final String Function(int) digits;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const limit = PrayerTuning.maxOffset;
    return PrayerStepRow(
      prayer: prayer,
      time: time,
      note: calculated,
      label: switch (minutes) {
        0 => l10n.prayerTuningAsCalculated,
        < 0 => l10n.prayerTuningEarlier(
          l10n.minutesCount(-minutes, digits(-minutes)),
        ),
        _ => l10n.prayerTuningLater(
          l10n.minutesCount(minutes, digits(minutes)),
        ),
      },
      highlighted: minutes != 0,
      decreaseLabel: l10n.prayerTuningEarlierButton,
      increaseLabel: l10n.prayerTuningLaterButton,
      onDecrease: minutes > -limit ? () => onChanged(minutes - 1) : null,
      onIncrease: minutes < limit ? () => onChanged(minutes + 1) : null,
    );
  }
}

/// Summer time: follow the phone, or say what the place is on.
class _DaylightSection extends ConsumerWidget {
  const _DaylightSection({required this.settings});

  final PrayerSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final now = ref.watch(clockProvider)();
    final phoneOnSummer = DaylightSaving.deviceOnSummerTime(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(
          title: l10n.prayerTuningDaylightTitle,
          subtitle: l10n.prayerTuningDaylightHint,
        ),
        AppSegmentedControl<DaylightSaving>(
          segments: {
            DaylightSaving.automatic: l10n.prayerTuningDaylightAuto,
            DaylightSaving.summer: l10n.prayerTuningDaylightSummer,
            DaylightSaving.winter: l10n.prayerTuningDaylightWinter,
          },
          value: settings.daylight,
          onChanged: ref.read(prayerProvider.notifier).setDaylight,
        ),
        const SizedBox(height: 8),
        AppNotice(
          phoneOnSummer
              ? l10n.prayerTuningPhoneSummer
              : l10n.prayerTuningPhoneWinter,
          icon: Icons.schedule,
        ),
        if (settings.daylight.shiftOn(now) != 0)
          AppNotice(l10n.prayerTuningDaylightShifted, icon: Icons.update),
      ],
    );
  }
}

/// The height above sea level: whether the times count it, and from where.
/// Changed in a sheet ([showElevationSheet]).
class _ElevationSection extends ConsumerWidget {
  const _ElevationSection({required this.state});

  /// The choices and the place; null while they are read, when the card
  /// says nothing of the height.
  final PrayerState? state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final state = this.state;
    final place = state?.place;
    final used = state?.tuning.elevation ?? 0;
    String metres(int value) => l10n.metersCount(digits(value));
    final status = switch (state?.settings.elevationSource) {
      null => '',
      ElevationSource.off => l10n.prayerTuningElevationOff,
      ElevationSource.device when place?.altitude == null =>
        l10n.prayerTuningElevationAutoUnknown,
      ElevationSource.device => l10n.prayerTuningElevationAuto(metres(used)),
      ElevationSource.manual => metres(used),
    };
    final shift = place == null
        ? null
        : PrayerElevation.shift(place, ref.watch(clockProvider)(), used);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(
          title: l10n.prayerTuningElevationTitle,
          subtitle: l10n.prayerTuningElevationHint,
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppLabelValueRow(
                label: Text(
                  l10n.prayerTuningElevationStatus,
                  style: theme.textTheme.bodyLarge,
                ),
                value: Text(
                  status,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (shift != null && shift.sunset > 0) ...[
                const SizedBox(height: 8),
                AppNotice(
                  l10n.prayerTuningElevationEffect(
                    l10n.minutesCount(shift.sunset, digits(shift.sunset)),
                  ),
                  icon: Icons.landscape_outlined,
                ),
              ],
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.tonalIcon(
                  onPressed: () => showElevationSheet(context),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(l10n.prayerTuningElevationEdit),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The Hijri date moved by a day or two.
class _HijriSection extends ConsumerWidget {
  const _HijriSection({required this.shift});

  final int shift;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final displayDigits = ref.watch(displayDigitsFormatterProvider);
    final notifier = ref.read(prayerProvider.notifier);
    final today = HijriDate.of(ref.watch(clockProvider)(), shift: shift);
    const limit = PrayerSettings.maxHijriShift;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(
          title: l10n.prayerTuningHijriTitle,
          subtitle: l10n.prayerTuningHijriHint,
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The date itself first: that is what the person is correcting.
              Text(
                l10n.prayerTuningHijriToday(
                  hijriLabel(l10n, today, displayDigits),
                ),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              AppStepper(
                label: label(l10n, shift),
                highlighted: shift != 0,
                decreaseLabel: l10n.prayerTuningHijriBackButton,
                increaseLabel: l10n.prayerTuningHijriForwardButton,
                onDecrease: shift > -limit
                    ? () => notifier.setHijriShift(shift - 1)
                    : null,
                onIncrease: shift < limit
                    ? () => notifier.setHijriShift(shift + 1)
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// How far the date is moved, in words.
  static String label(AppLocalizations l10n, int shift) => switch (shift) {
    0 => l10n.prayerTuningHijriNone,
    < 0 => l10n.prayerTuningHijriBack(-shift),
    _ => l10n.prayerTuningHijriForward(shift),
  };
}
