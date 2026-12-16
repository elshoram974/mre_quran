import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quick_actions/quick_actions.dart';

import '../core/features/app_feature.dart';
import '../core/features/features_provider.dart';
import '../core/l10n/l10n.dart';
import '../features/startup/application/startup_providers.dart';
import '../l10n/generated/app_localizations.dart';
import 'reminder_opener.dart';
import 'router.dart';
import 'shortcut_usage.dart';

/// The shortcuts a long press on the app's icon can offer. The first
/// [shown] are offered: the features used last, then the rest in this order.
enum AppShortcut {
  /// The prayer times, with the adhan.
  prayerTimes(AppRoute.prayerTimes, 'ic_shortcut_prayer'),

  /// The adhkar.
  adhkar(AppRoute.toolsAdhkar, 'ic_shortcut_adhkar'),

  /// The Qibla compass.
  qibla(AppRoute.qibla, 'ic_shortcut_qibla'),

  /// The Mushaf, at the page last read. The app opens on it, so going back to
  /// it is not counted as a use.
  reader(AppRoute.reader, 'ic_shortcut_reader'),

  /// The Listen tab.
  listen(AppRoute.listen, 'ic_shortcut_listen'),

  /// The children's lessons.
  teaching(AppRoute.teaching, 'ic_shortcut_teaching'),

  /// The mosques nearest the person.
  mosques(AppRoute.mosques, 'ic_shortcut_mosques'),

  /// The duas.
  duas(AppRoute.toolsDuas, 'ic_shortcut_duas'),

  /// The prayer times of a Hijri month.
  prayerCalendar(AppRoute.prayerCalendar, 'ic_shortcut_calendar'),

  /// The prayer guide.
  prayerGuide(AppRoute.prayerGuide, 'ic_shortcut_guide'),

  /// The alarms before or after a prayer.
  prayerAlarms(AppRoute.prayerAlarms, 'ic_shortcut_alarms'),

  /// The reminders.
  reminders(AppRoute.reminders, 'ic_shortcut_reminders'),

  /// The recitation playlists.
  playlists(AppRoute.listenPlaylists, 'ic_shortcut_playlists'),

  /// Searching the Quran.
  search(AppRoute.quranSearch, 'ic_shortcut_search');

  const AppShortcut(this.route, this.icon);

  /// How many are offered: what launchers and iOS show.
  static const int shown = 4;

  /// The page it opens.
  final AppRoute route;

  /// The icon's name: an Android drawable and an iOS image set, drawn by
  /// `tool/app_icon/render_shortcut_icons_test.dart`.
  final String icon;

  /// Whether [features] let it be offered.
  bool offered(Features features) =>
      features.has(AppFeature.appShortcuts) &&
      isLocationAllowed(features, route.path);

  /// The shortcut's name in [l10n].
  String title(AppLocalizations l10n) => switch (this) {
    AppShortcut.prayerTimes => l10n.shortcutPrayer,
    AppShortcut.adhkar => l10n.toolsAdhkar,
    AppShortcut.qibla => l10n.qiblaTitle,
    AppShortcut.reader => l10n.shortcutReader,
    AppShortcut.listen => l10n.listenToolsTitle,
    AppShortcut.teaching => l10n.teachingTitle,
    AppShortcut.mosques => l10n.mosquesTitle,
    AppShortcut.duas => l10n.toolsDuas,
    AppShortcut.prayerCalendar => l10n.prayerCalendarTitle,
    AppShortcut.prayerGuide => l10n.toolsPrayer,
    AppShortcut.prayerAlarms => l10n.alarmsTitle,
    AppShortcut.reminders => l10n.adhkarReminders,
    AppShortcut.playlists => l10n.playlistsTitle,
    AppShortcut.search => l10n.searchQuran,
  };

  /// Opens the shortcut's screen with [router], over no sheet left open.
  /// Completes once the router has been told, not when the screen closes.
  Future<void> open(GoRouter router) async {
    closeOpenSheets(router);
    // A tab's page, or one of the Tools tab's: gone to, so back leads to the
    // tab, as from a notification. Anything else goes over what is open.
    if (AppRoute.tabs.contains(route) ||
        route.path.startsWith('${AppRoute.tools.path}/')) {
      router.go(route.path);
    } else {
      unawaited(router.push<void>(route.path));
    }
  }

  /// The feature whose page [stack] ends on, the open pages' locations from
  /// the bottom up; null for a page no shortcut counts.
  static AppShortcut? at(List<String> stack) {
    final leaf = stack.last;
    // A list of adhkar or of duas: the page it was opened from says which.
    if (leaf.startsWith('/adhkar/') || leaf.startsWith('/adhkar-group/')) {
      return stack.any((l) => l.startsWith(AppRoute.toolsDuas.path))
          ? duas
          : adhkar;
    }
    // The car player and the downloads are under the Listen tab's path.
    if (leaf == listen.route.path) return listen;
    for (final shortcut in values) {
      if (shortcut == reader || shortcut == listen) continue;
      final path = shortcut.route.path;
      if (leaf == path || leaf.startsWith('$path/')) return shortcut;
    }
    return null;
  }
}

/// What to offer: what was used last first, then the rest in their order, as
/// far as [features] allow, [AppShortcut.shown] at most.
List<AppShortcut> shortcutsToOffer(
  Features features,
  List<AppShortcut> recent,
) => [
  ...recent,
  for (final shortcut in AppShortcut.values)
    if (!recent.contains(shortcut)) shortcut,
].where((s) => s.offered(features)).take(AppShortcut.shown).toList();

/// The system's quick actions. Tests replace it.
final quickActionsProvider = Provider<QuickActions>(
  (ref) => const QuickActions(),
);

/// Offers the [AppShortcut]s on the app's icon, named in the app's language,
/// the features used last first, and opens the one tapped, also when it is
/// what started the app.
class AppShortcutsScope extends ConsumerStatefulWidget {
  /// Creates the scope over [child].
  const AppShortcutsScope({super.key, required this.child});

  /// The app.
  final Widget child;

  @override
  ConsumerState<AppShortcutsScope> createState() => _AppShortcutsScopeState();
}

class _AppShortcutsScopeState extends ConsumerState<AppShortcutsScope> {
  late final GoRouter _router;

  /// The features used, the last first.
  List<AppShortcut> _recent = const [];

  /// The open pages' locations when the router last changed.
  List<String> _stack = const [];

  /// What the system was last handed, and in which language.
  List<AppShortcut>? _offered;
  String? _language;

  @override
  void initState() {
    super.initState();
    _router = ref.read(routerProvider);
    _router.routerDelegate.addListener(_onRoute);
    _onRoute();
    unawaited(_load());
    unawaited(
      ref.read(quickActionsProvider).initialize((type) {
        for (final shortcut in AppShortcut.values) {
          if (shortcut.name == type) {
            final launch = ref.read(launchTargetProvider.notifier);
            if (shortcut != AppShortcut.reader) launch.openedElsewhere();
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              unawaited(shortcut.open(_router).whenComplete(launch.opened));
            });
            WidgetsBinding.instance.ensureVisualUpdate();
          }
        }
      }),
    );
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_onRoute);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _offer();
  }

  Future<void> _load() async {
    final names = await ref.read(shortcutUsageRepositoryProvider).load();
    if (!mounted) return;
    final kept = [
      for (final name in names)
        for (final shortcut in AppShortcut.values)
          if (shortcut.name == name) shortcut,
    ];
    // A page opened while the list was read stays ahead of it.
    _recent = [
      ..._recent,
      for (final shortcut in kept)
        if (!_recent.contains(shortcut)) shortcut,
    ];
    _offer();
  }

  /// Puts a feature gone into ahead of the others. Closing a page shows what
  /// was under it, which is not a use of it.
  void _onRoute() {
    final before = _stack;
    final stack = _locations(
      _router.routerDelegate.currentConfiguration.matches,
    );
    _stack = stack;
    if (before.isEmpty || stack.isEmpty || before.contains(stack.last)) return;
    final used = AppShortcut.at(stack);
    if (used == null || _recent.firstOrNull == used) return;
    _recent = [
      used,
      for (final shortcut in _recent)
        if (shortcut != used) shortcut,
    ];
    unawaited(
      ref.read(shortcutUsageRepositoryProvider).save([
        for (final shortcut in _recent) shortcut.name,
      ]),
    );
    _offer();
  }

  static List<String> _locations(List<RouteMatchBase> matches) => [
    for (final match in matches)
      if (match is ShellRouteMatch)
        ..._locations(match.matches)
      else
        match.matchedLocation,
  ];

  /// Hands the system the shortcuts, when they or the app's language changed.
  void _offer() {
    if (!mounted) return;
    final l10n = context.l10n;
    final next = shortcutsToOffer(ref.read(featuresProvider), _recent);
    if (l10n.localeName == _language && listEquals(next, _offered)) return;
    _language = l10n.localeName;
    _offered = next;
    unawaited(
      ref.read(quickActionsProvider).setShortcutItems([
        for (final shortcut in next)
          ShortcutItem(
            type: shortcut.name,
            localizedTitle: shortcut.title(l10n),
            icon: shortcut.icon,
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(featuresProvider, (_, _) => _offer());
    return widget.child;
  }
}
