import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/ticking_clock.dart';
import '../../../core/widgets/app_directional_icon.dart';
import '../../../core/widgets/app_inert.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/empty_state.dart';
import '../../settings/application/digits_provider.dart';
import '../application/prayer_month_provider.dart';
import '../application/prayer_provider.dart';
import '../domain/hijri_month.dart';
import '../domain/prayer_times.dart';
import 'prayer_calendar_day.dart';
import 'prayer_labels.dart';
import 'prayer_no_place.dart';
import '../../permissions/presentation/permission_warning.dart';

/// The prayer times of a whole Hijri month, a day to a card, one month at a
/// time: the arrows or a swipe move between months, and «today» comes back.
class PrayerCalendarPage extends ConsumerStatefulWidget {
  /// Creates the page.
  const PrayerCalendarPage({super.key});

  @override
  ConsumerState<PrayerCalendarPage> createState() => _PrayerCalendarPageState();
}

class _PrayerCalendarPageState extends ConsumerState<PrayerCalendarPage> {
  /// The months side by side; made when the choices are first read, as the
  /// month of today follows the person's Hijri date.
  PageController? _pages;

  /// The month shown, once there are pages.
  HijriMonth? _month;

  /// Bumped to ask the month on screen to scroll to today.
  final ValueNotifier<int> _reveal = ValueNotifier(0);

  PrayerResult _result = PrayerResult.ok;

  @override
  void dispose() {
    _pages?.dispose();
    _reveal.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    final result = await ref.read(prayerProvider.notifier).locate();
    if (!mounted) return;
    setState(() => _result = result);
    if (result == PrayerResult.locationDenied) {
      await warnLocation(context, ref, retry: _locate);
    }
  }

  /// Moves to [month]: sliding to the one next to this, at once to one further
  /// off or with animations off.
  void _go(HijriMonth month) {
    final pages = _pages;
    final from = _month;
    if (pages == null || from == null) return;
    final page = month.monthsSince(HijriMonth.first);
    if (MediaQuery.disableAnimationsOf(context) ||
        month.monthsSince(from).abs() > 1) {
      pages.jumpToPage(page);
    } else {
      unawaited(
        pages.animateToPage(
          page,
          duration: AppTokens.motionMedium,
          curve: Curves.easeInOut,
        ),
      );
    }
  }

  void _showToday(HijriMonth todayMonth) {
    if (_month == todayMonth) {
      _reveal.value++;
    } else {
      _go(todayMonth);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(prayerProvider);
    final data = state.value;
    final today = ref.watch(
      tickingNowProvider.select(
        (now) => DateTime(now.year, now.month, now.day),
      ),
    );
    final todayMonth = HijriMonth.of(
      today,
      shift: ref.watch(hijriShiftProvider),
    );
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
          onLocate: _locate,
          onChooseMap: () => context.push(AppRoute.prayerLocationPicker.path),
        ),
      );
    } else {
      if (data != null && _pages == null) {
        _month = todayMonth;
        _pages = PageController(
          initialPage: todayMonth.monthsSince(HijriMonth.first),
        );
      }
      body = ContentContainer(
        key: const ValueKey(#month),
        child: AppInert(
          inert: data == null,
          child: _Months(
            pages: _pages,
            month: _month ?? todayMonth,
            today: today,
            reveal: _reveal,
            onMonth: (month) => setState(() => _month = month),
            onGo: _go,
            onToday: () => _showToday(todayMonth),
          ),
        ),
      );
    }
    return AppPageScaffold(
      title: l10n.prayerCalendarTitle,
      loading: data == null && !state.hasError,
      body: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppTokens.motionMedium,
        child: body,
      ),
    );
  }
}

/// The month on screen under its header, the months beside it a swipe away.
class _Months extends StatelessWidget {
  const _Months({
    required this.pages,
    required this.month,
    required this.today,
    required this.reveal,
    required this.onMonth,
    required this.onGo,
    required this.onToday,
  });

  /// Null while the choices are read, when only [month] is drawn.
  final PageController? pages;

  /// The month the header names.
  final HijriMonth month;
  final DateTime today;
  final ValueListenable<int> reveal;

  /// Called as a swipe or a slide reaches another month.
  final ValueChanged<HijriMonth> onMonth;

  /// Moves to a month.
  final ValueChanged<HijriMonth> onGo;
  final VoidCallback onToday;

  Widget _header(HijriMonth month) => _MonthHeader(
    month: month,
    onPrevious: month == HijriMonth.first ? null : () => onGo(month.plus(-1)),
    onNext: month == HijriMonth.last ? null : () => onGo(month.plus(1)),
    onToday: onToday,
  );

  @override
  Widget build(BuildContext context) {
    // A short window (a phone on its side) has no room to hold the month's
    // name still over the days: it scrolls with them.
    final pinned =
        MediaQuery.sizeOf(context).height >= ShellNavigation.shortWindowHeight;
    _Month view(HijriMonth month) => _Month(
      key: ValueKey(month),
      month: month,
      today: today,
      reveal: reveal,
      header: pinned ? null : _header(month),
    );
    final pages = this.pages;
    final months = pages == null
        ? view(month)
        : PageView.builder(
            controller: pages,
            itemCount: HijriMonth.last.monthsSince(HijriMonth.first) + 1,
            onPageChanged: (page) => onMonth(HijriMonth.first.plus(page)),
            itemBuilder: (context, page) => view(HijriMonth.first.plus(page)),
          );
    if (!pinned) return months;
    final padding = pagePadding(context);
    return Column(
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(
            start: padding.start,
            end: padding.end,
            top: MediaQuery.paddingOf(context).top + AppTokens.spaceSmall,
          ),
          child: _header(month),
        ),
        Expanded(child: months),
      ],
    );
  }
}

/// The month's name and year, the Gregorian days it runs over, and the way to
/// the months beside it and back to today.
class _MonthHeader extends ConsumerWidget {
  const _MonthHeader({
    required this.month,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final HijriMonth month;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(displayDigitsFormatterProvider);
    final days = ref.watch(prayerMonthProvider(month));
    final date = DateFormat.yMMMd(Localizations.localeOf(context).languageCode);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Said again by a screen reader when the month changes.
        Semantics(
          header: true,
          liveRegion: true,
          child: Column(
            children: [
              Text(
                l10n.hijriMonthYear(
                  hijriMonthName(l10n, month.month),
                  digits('${month.year}'),
                ),
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              Text(
                l10n.calendarSpan(
                  digits(date.format(days.first.date)),
                  digits(date.format(days.last.date)),
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        // Under the name, so large text has the whole width for it.
        Row(
          children: [
            IconButton(
              tooltip: l10n.calendarPreviousMonth,
              onPressed: onPrevious,
              icon: const AppBackChevron(),
            ),
            Expanded(
              child: Center(
                child: TextButton.icon(
                  onPressed: onToday,
                  icon: const Icon(Icons.today_outlined),
                  label: Text(l10n.calendarToday),
                ),
              ),
            ),
            IconButton(
              tooltip: l10n.calendarNextMonth,
              onPressed: onNext,
              icon: const AppForwardChevron(),
            ),
          ],
        ),
      ],
    );
  }
}

/// The days of one month, scrolled to today when it is among them.
class _Month extends ConsumerStatefulWidget {
  const _Month({
    super.key,
    required this.month,
    required this.today,
    required this.reveal,
    this.header,
  });

  final HijriMonth month;
  final DateTime today;

  /// Notifies when today is to be scrolled to again.
  final ValueListenable<int> reveal;

  /// The month's header, where it scrolls with the days.
  final Widget? header;

  @override
  ConsumerState<_Month> createState() => _MonthState();
}

class _MonthState extends ConsumerState<_Month> {
  // Each visit to a month starts afresh: today, or the first day.
  final ScrollController _scroll = ScrollController(keepScrollOffset: false);
  final GlobalKey _today = GlobalKey();

  /// Where down the list today comes to rest: a little of the day before it
  /// shows, so the list plainly goes back too.
  static const double _todayAt = 0.15;

  @override
  void initState() {
    super.initState();
    widget.reveal.addListener(_glideToToday);
    WidgetsBinding.instance.addPostFrameCallback((_) => _showToday());
  }

  @override
  void dispose() {
    widget.reveal.removeListener(_glideToToday);
    _scroll.dispose();
    super.dispose();
  }

  void _glideToToday() => _showToday(glide: true);

  void _showToday({bool glide = false}) {
    final card = mounted ? _today.currentContext?.findRenderObject() : null;
    if (card is! RenderBox || !_scroll.hasClients) return;
    // A card taller than the list (large text) starts at its top, or its
    // date would be cut off.
    final fits = card.size.height < _scroll.position.viewportDimension;
    // This list only: `Scrollable.ensureVisible` would move the months too.
    unawaited(
      _scroll.position.ensureVisible(
        card,
        alignment: fits ? _todayAt : 0,
        duration: glide && !MediaQuery.disableAnimationsOf(context)
            ? AppTokens.motionMedium
            : Duration.zero,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final days = ref.watch(prayerMonthProvider(widget.month));
    final digits = ref.watch(displayDigitsFormatterProvider);
    final padding = pagePadding(context);
    final header = widget.header;
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = PrayerCalendarLayout.of(
          context,
          constraints.maxWidth -
              padding.start -
              padding.end -
              2 * AppTokens.spaceMedium -
              // The card's edge.
              2,
        );
        // Every day is built, so today can be scrolled to; a month has thirty
        // at most.
        return SingleChildScrollView(
          controller: _scroll,
          padding: EdgeInsetsDirectional.only(
            start: padding.start,
            end: padding.end,
            top: header == null ? AppTokens.spaceSmall : padding.top,
            bottom: padding.bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?header,
              // Said, as on the prayer times page, so nobody takes another
              // latitude's times for the place's own.
              if (days.any((day) => day.times?.estimated ?? false))
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    bottom: AppTokens.spaceMedium,
                  ),
                  child: AppNotice(
                    l10n.prayerEstimatedNotice(
                      formatPrayerDegrees(
                        PrayerDay.polarFallbackLatitude,
                        digits,
                      ),
                    ),
                  ),
                ),
              for (final day in days)
                Padding(
                  key: DateUtils.isSameDay(day.date, widget.today)
                      ? _today
                      : ValueKey(day.hijriDay),
                  padding: const EdgeInsetsDirectional.only(
                    bottom: AppTokens.spaceSmall,
                  ),
                  child: PrayerCalendarDay(
                    day: day,
                    today: DateUtils.isSameDay(day.date, widget.today),
                    layout: layout,
                    digits: digits,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
