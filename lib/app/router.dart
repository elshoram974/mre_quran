import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'dart:async';

import 'package:flutter/widgets.dart';

import '../core/diagnostics/app_logger.dart';
import '../core/theme/app_tokens.dart';
import '../core/widgets/app_pin_map.dart';
import '../features/ayah_video/application/video_editor.dart';
import '../features/ayah_video/presentation/ayah_video_page.dart';
import '../features/ayah_video/presentation/saved_videos_page.dart';
import '../features/ayah_video/presentation/video_viewer_page.dart';
import '../features/quran_text/domain/ayah_range.dart';
import '../features/mushaf/domain/mushaf_edition.dart';
import '../features/quran_index/domain/quran_metadata.dart';
import '../features/occasions/presentation/occasions_page.dart';
import '../features/about/presentation/licences_page.dart';
import '../features/home_widgets/presentation/home_widgets_page.dart';
import '../features/adhkar/presentation/adhkar_favorites_page.dart';
import '../features/adhkar/presentation/adhkar_group_page.dart';
import '../features/adhkar/domain/adhkar_collection.dart';
import '../features/arbaeen/domain/arbaeen.dart';
import '../features/arbaeen/presentation/arbaeen_hadith_page.dart';
import '../features/arbaeen/presentation/arbaeen_page.dart';
import '../features/tasbih/presentation/tasbih_page.dart';
import '../features/teaching/domain/teaching.dart';
import '../features/teaching/presentation/teaching_page.dart';
import '../features/teaching/presentation/teaching_surah_page.dart';
import '../features/tools/domain/tools_section.dart';
import '../features/tools/presentation/tools_search_page.dart';
import '../features/adhkar/presentation/adhkar_section_page.dart';
import '../features/adhkar/presentation/adhkar_session_page.dart';
import '../features/prayer_guide/presentation/prayer_guide_compare_page.dart';
import '../features/prayer_guide/presentation/prayer_guide_page.dart';
import '../features/prayer_guide/presentation/prayer_guide_topic_page.dart';
import '../features/tools/presentation/tools_page.dart';
import '../features/mushaf/presentation/mushaf_page.dart';
import '../features/recitation/presentation/car_mode_page.dart';
import '../features/recitation/presentation/downloads_page.dart';
import '../features/recitation/presentation/listen_page.dart';
import '../features/recitation/presentation/playlist_detail_page.dart';
import '../features/recitation/presentation/playlists_page.dart';
import '../features/recitation/presentation/sleep_screen.dart';
import '../features/adhan/presentation/adhan_page.dart';
import '../features/prayer/domain/prayer_times.dart';
import '../features/prayer/presentation/prayer_times_page.dart';
import '../features/prayer_hadith/presentation/prayer_hadith_page.dart';
import '../features/prayer/presentation/iqama_page.dart';
import '../features/prayer/presentation/prayer_alarms_page.dart';
import '../features/prayer/presentation/prayer_calendar_page.dart';
import '../features/prayer/presentation/prayer_location_picker_page.dart';
import '../features/prayer/presentation/prayer_tuning_page.dart';
import '../features/reminders/presentation/reminder_editor_page.dart';
import '../features/reminders/presentation/reminders_page.dart';
import '../features/prayer/presentation/qibla_page.dart';
import '../features/mosques/domain/mosque.dart';
import '../features/mosques/presentation/mosque_add_page.dart';
import '../features/mosques/presentation/mosque_map_page.dart';
import '../features/mosques/presentation/mosques_page.dart';
import '../features/quran_index/presentation/quran_index_page.dart';
import '../features/quran_text/presentation/quran_search_page.dart';
import '../features/recitation/presentation/recitation_listened_page.dart';
import '../features/recitation/presentation/recitation_storage_page.dart';
import '../features/quran_text/presentation/tafsir_downloads_page.dart';
import '../features/settings/presentation/offline_hub_page.dart';
import '../features/settings/presentation/offline_settings_page.dart';
import '../features/privacy/presentation/privacy_policy_page.dart';
import '../features/settings/presentation/privacy_settings_page.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/settings/presentation/view_settings_page.dart';
import '../features/startup/application/startup_providers.dart';
import 'app_shell.dart';
import 'shell/mini_player_layer.dart';
import 'reminder_opener.dart';
import '../core/notifications/reminder_scheduler_provider.dart';
import '../core/features/app_feature.dart';
import '../core/features/features_provider.dart';
import '../core/widgets/snack_bars_over_modals.dart';

/// What lies over the pages, for the snack bar to be drawn above it.
final modalRoutesProvider = Provider<ModalRoutes>((ref) => ModalRoutes());

/// App-wide declarative routes and persistent navigation branches.
final routerProvider = Provider<GoRouter>((ref) {
  // Pages pushed over the shell, the tab bar with it. A route nested under a
  // tab names it, so a link to the route opens the tab under it.
  final root = GlobalKey<NavigatorState>(debugLabel: 'root');
  // A feature turned off while the app is open leaves its page at once.
  final features = ValueNotifier(ref.read(featuresProvider));
  ref.listen(featuresProvider, (_, next) => features.value = next);
  ref.onDispose(features.dispose);
  final router = GoRouter(
    navigatorKey: root,
    observers: [ref.watch(modalRoutesProvider)],
    refreshListenable: features,
    // A page of a feature that is off (a notification, a widget or an old
    // link may name one) opens the Mushaf.
    redirect: (context, state) =>
        isLocationAllowed(features.value, state.uri.path)
        ? null
        : AppRoute.reader.path,
    initialLocation: ref.read(initialLocationProvider),
    // A link the app does not know (an old widget's, or another app's with
    // the same scheme) opens the Mushaf instead of go_router's English error
    // page, whose button leads nowhere.
    onException: (context, state, router) {
      AppLogger.debug('Unknown link opened the Mushaf');
      router.go(AppRoute.reader.path);
    },
    routes: [
      StatefulShellRoute(
        navigatorContainerBuilder: (context, shell, children) =>
            _ShellBranches(index: shell.currentIndex, children: children),
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoute.reader.path,
                builder: (context, state) => const MushafPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoute.listen.path,
                builder: (context, state) => const ListenPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoute.tools.path,
                builder: (context, state) => const ToolsPage(),
                routes: toolsRoutes(root),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoute.prayerTimes.path,
                builder: (context, state) => const PrayerTimesPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoute.settings.path,
                builder: (context, state) => const SettingsPage(),
              ),
            ],
          ),
        ],
      ),
      // An old home-screen widget may still link to a path that has moved.
      for (final MapEntry(key: old, value: now) in AppRoute.moved.entries)
        GoRoute(path: old, redirect: (context, state) => now),
      GoRoute(
        path: AppRoute.ayahVideo.path,
        redirect: (context, state) =>
            _videoStart(state.uri) == null ? AppRoute.reader.path : null,
        pageBuilder: (context, state) => _page(
          context,
          state,
          AyahVideoPage(start: _videoStart(state.uri)!),
          player: false,
        ),
      ),
      GoRoute(
        path: AppRoute.ayahVideoWatch.path,
        redirect: (context, state) =>
            state.uri.queryParameters.containsKey('made') ||
                state.uri.queryParameters.containsKey('background')
            ? null
            : AppRoute.reader.path,
        pageBuilder: (context, state) => _page(
          context,
          state,
          VideoViewerPage(
            madeId: state.uri.queryParameters['made'],
            backgroundId: state.uri.queryParameters['background'],
          ),
          player: false,
        ),
      ),
      GoRoute(
        path: AppRoute.listenSleep.path,
        pageBuilder: (context, state) =>
            _page(context, state, const SleepScreen(), player: false),
      ),
      GoRoute(
        path: AppRoute.listenPlaylists.path,
        pageBuilder: (context, state) =>
            _page(context, state, const PlaylistsPage()),
      ),
      GoRoute(
        path: AppRoute.listenDownloads.path,
        pageBuilder: (context, state) =>
            _page(context, state, const DownloadsPage()),
      ),
      GoRoute(
        path: AppRoute.listenCar.path,
        pageBuilder: (context, state) =>
            _page(context, state, const CarModePage(), player: false),
      ),
      GoRoute(
        path: AppRoute.listenPlaylist.path,
        pageBuilder: (context, state) => _page(
          context,
          state,
          PlaylistDetailPage(playlistId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: AppRoute.quranSearch.path,
        pageBuilder: (context, state) =>
            _page(context, state, const QuranSearchPage()),
      ),
      GoRoute(
        path: AppRoute.quranIndex.path,
        pageBuilder: (context, state) =>
            _page(context, state, const QuranIndexPage()),
      ),
      GoRoute(
        path: AppRoute.adhkarSession.path,
        pageBuilder: (context, state) => _page(
          context,
          state,
          AdhkarSessionPage(collectionId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: AppRoute.adhkarFavorites.path,
        pageBuilder: (context, state) =>
            _page(context, state, const AdhkarFavoritesPage()),
      ),
      GoRoute(
        path: AppRoute.adhkarGroup.path,
        pageBuilder: (context, state) => _page(
          context,
          state,
          AdhkarGroupPage(groupId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: AppRoute.prayerLocationPicker.path,
        pageBuilder: (context, state) =>
            _page(context, state, const PrayerLocationPickerPage()),
      ),
      GoRoute(
        path: AppRoute.adhan.path,
        pageBuilder: (context, state) =>
            _page(context, state, const AdhanPage(), player: false),
      ),
      GoRoute(
        path: AppRoute.reminders.path,
        pageBuilder: (context, state) =>
            _page(context, state, const RemindersPage()),
      ),
      GoRoute(
        path: AppRoute.reminderEdit.path,
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'];
          return _page(
            context,
            state,
            ReminderEditorPage(reminderId: id == 'new' ? null : id),
          );
        },
      ),
      GoRoute(
        path: AppRoute.prayerHadith.path,
        pageBuilder: (context, state) => _page(
          context,
          state,
          PrayerHadithPage(id: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: AppRoute.prayerAlarms.path,
        pageBuilder: (context, state) =>
            _page(context, state, const PrayerAlarmsPage()),
      ),
      GoRoute(
        path: AppRoute.prayerAlarmEdit.path,
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'];
          return _page(
            context,
            state,
            PrayerAlarmEditorPage(alarmId: id == 'new' ? null : id),
          );
        },
      ),
      GoRoute(
        path: AppRoute.iqama.path,
        pageBuilder: (context, state) =>
            _page(context, state, const IqamaPage()),
      ),
      GoRoute(
        path: AppRoute.prayerCalendar.path,
        pageBuilder: (context, state) =>
            _page(context, state, const PrayerCalendarPage()),
      ),
      GoRoute(
        path: AppRoute.prayerTuning.path,
        pageBuilder: (context, state) =>
            _page(context, state, const PrayerTuningPage()),
      ),
      GoRoute(
        path: AppRoute.qibla.path,
        pageBuilder: (context, state) =>
            _page(context, state, const QiblaPage()),
      ),
      GoRoute(
        path: AppRoute.qiblaPlace.path,
        pageBuilder: (context, state) {
          final from = state.extra;
          return _page(
            context,
            state,
            PrayerLocationPickerPage.searchAround(
              owner: PlaceOwner.qibla,
              from: from is PrayerPlace ? from : null,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoute.mosques.path,
        pageBuilder: (context, state) =>
            _page(context, state, const MosquesPage()),
      ),
      GoRoute(
        path: AppRoute.mosquePlace.path,
        pageBuilder: (context, state) {
          final from = state.extra;
          return _page(
            context,
            state,
            PrayerLocationPickerPage.searchAround(
              from: from is PrayerPlace ? from : null,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoute.mosqueAdd.path,
        pageBuilder: (context, state) => _page(
          context,
          state,
          MosqueAddPage(
            existing: state.extra is Mosque ? state.extra! as Mosque : null,
          ),
        ),
      ),
      GoRoute(
        path: AppRoute.mosqueMap.path,
        pageBuilder: (context, state) {
          final start = state.extra;
          return _page(
            context,
            state,
            MosqueMapPage(
              initial: start is MapPoint
                  ? start
                  : (latitude: 0.0, longitude: 0.0),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoute.settingsView.path,
        pageBuilder: (context, state) =>
            _page(context, state, const ViewSettingsPage()),
      ),
      GoRoute(
        path: AppRoute.settingsDownloads.path,
        pageBuilder: (context, state) =>
            _page(context, state, const OfflineHubPage()),
      ),
      GoRoute(
        path: AppRoute.settingsTafsirDownloads.path,
        pageBuilder: (context, state) =>
            _page(context, state, const TafsirDownloadsPage()),
      ),
      GoRoute(
        path: AppRoute.settingsOffline.path,
        pageBuilder: (context, state) =>
            _page(context, state, const OfflineSettingsPage()),
      ),
      GoRoute(
        path: AppRoute.recitationStorage.path,
        pageBuilder: (context, state) =>
            _page(context, state, const RecitationStoragePage()),
      ),
      GoRoute(
        path: AppRoute.recitationStorageListened.path,
        pageBuilder: (context, state) =>
            _page(context, state, const RecitationListenedPage()),
      ),
      GoRoute(
        path: AppRoute.recitationStorageVideos.path,
        pageBuilder: (context, state) =>
            _page(context, state, const SavedVideosPage()),
      ),
      GoRoute(
        path: AppRoute.settingsPrivacy.path,
        pageBuilder: (context, state) =>
            _page(context, state, const PrivacySettingsPage()),
      ),
      GoRoute(
        path: AppRoute.privacyPolicy.path,
        pageBuilder: (context, state) =>
            _page(context, state, const PrivacyPolicyPage()),
      ),
      GoRoute(
        path: AppRoute.licences.path,
        pageBuilder: (context, state) =>
            _page(context, state, const LicencesPage()),
      ),
      GoRoute(
        path: AppRoute.widgets.path,
        pageBuilder: (context, state) =>
            _page(context, state, const HomeWidgetsPage()),
      ),
    ],
  );
  // WidgetKit supplies an absolute deep link through Flutter's router.
  void trackWidgetLink() {
    if (router.routeInformationProvider.value.uri.scheme == 'mrequran') {
      ref.read(launchTargetProvider.notifier)
        ..openedElsewhere()
        ..opened();
    }
  }

  router.routeInformationProvider.addListener(trackWidgetLink);
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (ref.mounted) trackWidgetLink();
  });
  // A reminder that launched the app opens what it points at, once the first
  // frame is up.
  final launch = ref.read(reminderSchedulerProvider).launchPayload;
  if (launch != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!ref.mounted) return;
      final target = ref.read(launchTargetProvider.notifier);
      unawaited(
        openReminder(
          router,
          launch,
          openSurah: ref.read(reminderSurahOpenerProvider),
          skipAlarm: ref.read(reminderAlarmSkipperProvider),
          features: ref.read(featuresProvider),
        ).whenComplete(target.opened),
      );
    });
  }
  ref.onDispose(() {
    router.routeInformationProvider.removeListener(trackWidgetLink);
    router.dispose();
  });
  return router;
});

/// Whether [features] let the page at [path] be shown. The reader, the
/// index, the settings and the licences always are.
bool isLocationAllowed(Features features, String path) {
  bool under(AppRoute route) =>
      path == route.path || path.startsWith('${route.path}/');
  final needed = switch (path) {
    _ when under(AppRoute.listenPlaylists) => [AppFeature.playlists],
    _ when under(AppRoute.listenDownloads) => [AppFeature.recitationDownloads],
    _ when under(AppRoute.listenCar) => [AppFeature.carMode],
    _ when under(AppRoute.listenSleep) => [AppFeature.sleepTimer],
    _ when under(AppRoute.ayahVideo) => [AppFeature.ayahVideo],
    _ when under(AppRoute.listen) => [AppFeature.listen],
    _ when under(AppRoute.recitationStorage) => [
      AppFeature.listen,
      AppFeature.readerListening,
    ],
    _ when under(AppRoute.settingsOffline) => [AppFeature.offlineMushaf],
    _ when under(AppRoute.settingsTafsirDownloads) => [AppFeature.tafsir],
    // The hub serves every kind kept on the phone.
    _ when under(AppRoute.settingsDownloads) => [
      AppFeature.offlineMushaf,
      AppFeature.tafsir,
      AppFeature.listen,
      AppFeature.readerListening,
    ],
    _ when under(AppRoute.teaching) => [AppFeature.teaching],
    _ when under(AppRoute.arbaeen) => [AppFeature.arbaeen],
    _ when under(AppRoute.tasbih) => [AppFeature.tasbih],
    _ when under(AppRoute.prayerGuide) => [AppFeature.prayerGuide],
    _ when under(AppRoute.toolsAdhkar) => [AppFeature.adhkar],
    _ when under(AppRoute.toolsDuas) => [AppFeature.duas],
    // One page serves the lists of both.
    _ when under(AppRoute.adhkarFavorites) => [
      AppFeature.adhkar,
      AppFeature.duas,
    ],
    _ when path.startsWith('/adhkar/') || path.startsWith('/adhkar-group/') => [
      AppFeature.adhkar,
      AppFeature.duas,
    ],
    _ when under(AppRoute.quranSearch) => [AppFeature.quranSearch],
    _ when under(AppRoute.mosqueAdd) => [AppFeature.mosqueReports],
    _ when under(AppRoute.mosques) => [AppFeature.mosques],
    _ when under(AppRoute.qibla) => [AppFeature.qibla],
    _ when under(AppRoute.prayerAlarms) => [AppFeature.prayerAlarms],
    _ when path.startsWith('/prayer-hadith/') => [AppFeature.prayerHadith],
    _
        when under(AppRoute.prayerTimes) ||
            under(AppRoute.prayerCalendar) ||
            under(AppRoute.prayerTuning) ||
            under(AppRoute.iqama) =>
      [AppFeature.prayerTimes],
    _ when under(AppRoute.adhan) => [AppFeature.adhan],
    _ when under(AppRoute.reminders) || under(AppRoute.occasions) => [
      AppFeature.reminders,
    ],
    _ when under(AppRoute.widgets) => [AppFeature.homeWidgets],
    _ => const <AppFeature>[],
  };
  return needed.isEmpty || features.any(needed);
}

/// Whether the tab [tab] has anything to offer under [features].
bool isTabAllowed(Features features, AppRoute tab) => switch (tab) {
  AppRoute.tools => features.any(const [
    AppFeature.listen,
    AppFeature.prayerGuide,
    AppFeature.adhkar,
    AppFeature.duas,
    AppFeature.tasbih,
    AppFeature.teaching,
    AppFeature.arbaeen,
    AppFeature.mosques,
    AppFeature.qibla,
    AppFeature.prayerAlarms,
    AppFeature.prayerTimes,
    AppFeature.reminders,
  ]),
  _ => isLocationAllowed(features, tab.path),
};

/// The pages under the Tools tab, shown on [root] over the shell: the prayer
/// guide, the adhkar and the duas, each with its own search, and the search
/// through all of them.
List<RouteBase> toolsRoutes([GlobalKey<NavigatorState>? root]) {
  GoRoute route(
    AppRoute route,
    Widget page, [
    List<RouteBase> under = const [],
  ]) => GoRoute(
    path: route.segment,
    parentNavigatorKey: root,
    pageBuilder: (context, state) => _page(context, state, page),
    routes: under,
  );
  return [
    route(AppRoute.teaching, const TeachingPage(), [
      GoRoute(
        path: AppRoute.teachingSurah.segment,
        parentNavigatorKey: root,
        redirect: (context, state) =>
            teachingSurahs.contains(
              int.tryParse(state.pathParameters['surah'] ?? ''),
            )
            ? null
            : AppRoute.teaching.path,
        pageBuilder: (context, state) {
          final surah = int.parse(state.pathParameters['surah']!);
          return _page(
            context,
            state,
            // The lesson has its own play buttons.
            TeachingSurahPage(key: ValueKey(surah), surah: surah),
            player: false,
          );
        },
      ),
    ]),
    route(AppRoute.tasbih, const TasbihPage()),
    route(AppRoute.occasions, const OccasionsPage()),
    route(AppRoute.arbaeen, const ArbaeenPage(), [
      GoRoute(
        path: AppRoute.arbaeenHadith.segment,
        parentNavigatorKey: root,
        redirect: (context, state) {
          final number = int.tryParse(state.pathParameters['number'] ?? '');
          return number != null && number >= 1 && number <= ArbaeenBook.count
              ? null
              : AppRoute.arbaeen.path;
        },
        pageBuilder: (context, state) => _page(
          context,
          state,
          ArbaeenHadithPage(number: int.parse(state.pathParameters['number']!)),
        ),
      ),
    ]),
    route(AppRoute.prayerGuide, const PrayerGuidePage(), [
      route(
        AppRoute.toolsPrayerSearch,
        const ToolsSearchPage(section: ToolsSection.prayer),
      ),
      route(AppRoute.prayerGuideCompare, const PrayerGuideComparePage()),
      GoRoute(
        // `topic/:id`, two segments under the guide.
        path: AppRoute.prayerGuideTopic.path.substring(
          AppRoute.prayerGuide.path.length + 1,
        ),
        parentNavigatorKey: root,
        pageBuilder: (context, state) => _page(
          context,
          state,
          PrayerGuideTopicPage(topicId: state.pathParameters['id']!),
        ),
      ),
    ]),
    for (final (section, page, search) in [
      (AdhkarSection.adhkar, AppRoute.toolsAdhkar, AppRoute.toolsAdhkarSearch),
      (AdhkarSection.duas, AppRoute.toolsDuas, AppRoute.toolsDuasSearch),
    ])
      route(page, AdhkarSectionPage(section: section), [
        route(search, ToolsSearchPage(section: ToolsSection.of(section))),
      ]),
    route(AppRoute.toolsSearch, const ToolsSearchPage()),
  ];
}

/// Keeps branch state mounted while the previous and current tabs cross-fade.
class _ShellBranches extends StatefulWidget {
  const _ShellBranches({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<_ShellBranches> createState() => _ShellBranchesState();
}

class _ShellBranchesState extends State<_ShellBranches> {
  late final Set<int> _visible = {widget.index};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _visible
        ..clear()
        ..add(widget.index);
    }
  }

  @override
  void didUpdateWidget(_ShellBranches oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (MediaQuery.disableAnimationsOf(context)) {
      _visible
        ..clear()
        ..add(widget.index);
    } else {
      _visible.add(widget.index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppTokens.motionMedium;
    return Stack(
      children: [
        for (var i = 0; i < widget.children.length; i++)
          Offstage(
            offstage: !_visible.contains(i),
            child: IgnorePointer(
              ignoring: i != widget.index,
              child: ExcludeSemantics(
                excluding: i != widget.index,
                child: AnimatedOpacity(
                  opacity: i == widget.index ? 1 : 0,
                  duration: duration,
                  onEnd: duration == Duration.zero
                      ? null
                      : () {
                          if (mounted &&
                              i != widget.index &&
                              _visible.contains(i)) {
                            setState(() => _visible.remove(i));
                          }
                        },
                  child: TickerMode(
                    enabled: i == widget.index,
                    child: widget.children[i],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Where the editor of an ayah video opens on [range] of the Mushaf with id
/// [editionId], recited by [reciterId] when given, or on the video made before
/// with id [madeId].
String ayahVideoLocation({
  required String editionId,
  required AyahRange range,
  String? madeId,
  String? reciterId,
}) {
  String at(AyahRef ayah) => '${ayah.surah}:${ayah.ayah}';
  return Uri(
    path: AppRoute.ayahVideo.path,
    queryParameters: {
      'mushaf': editionId,
      'from': at(range.start),
      'to': at(range.end),
      'made': ?madeId,
      'reciter': ?reciterId,
    },
  ).toString();
}

/// Where the videos made before are watched, from the one with id [madeId],
/// or the backgrounds, from the one with id [backgroundId].
String ayahVideoWatchLocation({String? madeId, String? backgroundId}) => Uri(
  path: AppRoute.ayahVideoWatch.path,
  queryParameters: {'made': ?madeId, 'background': ?backgroundId},
).toString();

/// What [ayahVideoLocation] wrote; null when it is not that.
VideoStart? _videoStart(Uri uri) {
  AyahRef? at(String key) {
    final parts = (uri.queryParameters[key] ?? '').split(':');
    final numbers = [for (final part in parts) int.tryParse(part) ?? 0];
    if (numbers.length != 2) return null;
    final [surah, ayah] = numbers;
    return surah >= 1 && surah <= 114 && ayah >= 1
        ? AyahRef(surah, ayah)
        : null;
  }

  final edition = MushafEditions.byId(uri.queryParameters['mushaf']);
  final from = at('from'), to = at('to');
  if (edition == null || from == null || to == null) return null;
  return (
    editionId: edition.id,
    range: AyahRange(from, to),
    madeId: uri.queryParameters['made'],
    reciterId: uri.queryParameters['reciter'],
  );
}

/// A page pushed over the shell. It carries the mini player while something is
/// recited, unless [player] is false: a page with its own controls (car,
/// sleep) or the full-screen adhan.
Page<void> _page(
  BuildContext context,
  GoRouterState state,
  Widget child, {
  bool player = true,
}) {
  final duration = MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : AppTokens.motionMedium;
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    child: player
        ? MiniPlayerLayer(enabled: true, pushed: true, child: child)
        : child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.98, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Stable paths used by navigation and tests.
enum AppRoute {
  reader('/reader'),
  listen('/listen'),
  listenPlaylists('/listen/playlists'),
  listenDownloads('/listen/downloads'),
  listenSleep('/listen/sleep'),
  listenPlaylist('/listen/playlists/:id'),
  listenCar('/listen/car'),
  ayahVideo('/ayah-video'),

  /// The videos made, or the backgrounds, one after the other.
  ayahVideoWatch('/ayah-video/watch'),
  tools('/tools'),
  teaching('/tools/teaching'),
  teachingSurah('/tools/teaching/:surah'),
  arbaeen('/tools/arbaeen'),
  arbaeenHadith('/tools/arbaeen/:number'),
  tasbih('/tools/tasbih'),
  prayerGuide('/tools/prayer'),
  toolsPrayerSearch('/tools/prayer/search'),
  prayerGuideCompare('/tools/prayer/compare'),
  prayerGuideTopic('/tools/prayer/topic/:id'),
  toolsAdhkar('/tools/adhkar'),
  toolsAdhkarSearch('/tools/adhkar/search'),
  toolsDuas('/tools/duas'),
  toolsDuasSearch('/tools/duas/search'),
  toolsSearch('/tools/search'),
  settings('/settings'),
  settingsView('/settings/view'),
  settingsDownloads('/settings/downloads'),
  settingsTafsirDownloads('/settings/downloads/tafsir'),
  settingsOffline('/settings/offline'),
  recitationStorage('/settings/recitation-storage'),

  /// What was only listened to and is kept.
  recitationStorageListened('/settings/recitation-storage/listened'),

  /// The videos made and the backgrounds downloaded.
  recitationStorageVideos('/settings/recitation-storage/videos'),
  settingsPrivacy('/settings/privacy'),
  privacyPolicy('/settings/privacy/policy'),
  licences('/licences'),
  widgets('/widgets'),
  quranIndex('/quran-index'),
  quranSearch('/quran-search'),
  adhkarSession('/adhkar/:id'),
  adhkarGroup('/adhkar-group/:id'),
  adhkarFavorites('/adhkar-favorites'),
  prayerTimes('/prayer-times'),
  prayerCalendar('/prayer-calendar'),
  prayerLocationPicker('/prayer-location'),
  qibla('/qibla'),
  mosques('/mosques'),
  mosqueAdd('/mosques/add'),
  mosqueMap('/mosques/map'),
  mosquePlace('/mosques/place'),
  qiblaPlace('/qibla/place'),
  adhan('/adhan'),
  prayerTuning('/prayer-tuning'),
  iqama('/iqama'),
  prayerHadith('/prayer-hadith/:id'),
  prayerAlarms('/prayer-alarms'),
  prayerAlarmEdit('/prayer-alarms/:id'),
  occasions('/tools/occasions'),
  reminders('/reminders'),
  reminderEdit('/reminders/:id');

  const AppRoute(this.path);
  final String path;

  /// The last segment of [path]: the path of a route nested under its parent.
  String get segment => path.substring(path.lastIndexOf('/') + 1);

  /// Paths the app no longer uses, and where each now leads. A saved last tab
  /// or a home-screen widget made by an older version may still name one.
  static const Map<String, String> moved = {
    // The Tools tab was the Adhkar tab.
    '/duas': '/tools',
  };

  /// Path that opens the adhkar collection [id].
  static String adhkarSessionPath(String id) => '/adhkar/$id';

  /// Path of the form for the reminder [id], or for a new one when null.
  static String reminderEditPath(String? id) => '/reminders/${id ?? 'new'}';

  /// Path of the form for the prayer alarm [id], or for a new one when null.
  static String prayerAlarmEditPath(String? id) =>
      '/prayer-alarms/${id ?? 'new'}';

  /// Path of the playlist [id].
  static String playlistPath(String id) =>
      listenPlaylist.path.replaceFirst(':id', Uri.encodeComponent(id));

  /// Path of the lesson of [surah].
  static String teachingSurahPath(int surah) =>
      teachingSurah.path.replaceFirst(':surah', '$surah');

  /// Path of the hadith numbered [number] of the forty.
  static String arbaeenHadithPath(int number) =>
      arbaeenHadith.path.replaceFirst(':number', '$number');

  /// Path of the page of the prayer hadith [id].
  static String prayerHadithPath(String id) =>
      prayerHadith.path.replaceFirst(':id', Uri.encodeComponent(id));

  /// Path of the prayer guide's topic [id].
  static String prayerGuideTopicPath(String id) =>
      prayerGuideTopic.path.replaceFirst(':id', id);

  /// Path that opens the adhkar group [id].
  static String adhkarGroupPath(String id) => '/adhkar-group/$id';

  /// Top-level tabs in navigation order. Must match the shell branches.
  static const List<AppRoute> tabs = [
    reader,
    listen,
    tools,
    prayerTimes,
    settings,
  ];
}
