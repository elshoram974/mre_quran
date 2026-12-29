import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../ayah_video/presentation/new_video.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/tools_feature_search.dart';
import '../domain/tools_feature.dart';

/// How a feature of the Tools tab is shown: its glyph, the line under its
/// name, and the page it opens. Its name is [ToolsFeatureWords.title].
extension ToolsFeatureView on ToolsFeature {
  /// The feature's glyph.
  IconData get icon => switch (this) {
    ToolsFeature.mosques => Icons.place_outlined,
    ToolsFeature.qibla => Icons.explore_outlined,
    ToolsFeature.prayerAlarms => Icons.alarm_outlined,
    ToolsFeature.prayerCalendar => Icons.calendar_month_outlined,
    ToolsFeature.occasions => Icons.event_outlined,
    ToolsFeature.tasbih => Icons.touch_app_outlined,
    ToolsFeature.teaching => Icons.school_outlined,
    ToolsFeature.arbaeen => Icons.menu_book_outlined,
    ToolsFeature.video => Icons.movie_outlined,
    ToolsFeature.mushafVideo => Icons.menu_book_rounded,
    ToolsFeature.listen => Icons.headphones_outlined,
  };

  /// What the feature does, under its name.
  String subtitle(AppLocalizations l10n) => switch (this) {
    ToolsFeature.mosques => l10n.mosquesTileSubtitle,
    ToolsFeature.qibla => l10n.qiblaTileSubtitle,
    ToolsFeature.prayerAlarms => l10n.alarmsTileSubtitle,
    ToolsFeature.prayerCalendar => l10n.prayerCalendarTileSubtitle,
    ToolsFeature.occasions => l10n.occasionsTileSubtitle,
    ToolsFeature.tasbih => l10n.tasbihTileSubtitle,
    ToolsFeature.teaching => l10n.teachingTileSubtitle,
    ToolsFeature.arbaeen => l10n.arbaeenTileSubtitle,
    ToolsFeature.video => l10n.videoToolsSubtitle,
    ToolsFeature.mushafVideo => l10n.mushafVideoToolsSubtitle,
    ToolsFeature.listen => l10n.listenToolsTileSubtitle,
  };

  /// The feature's page.
  AppRoute get route => switch (this) {
    ToolsFeature.mosques => AppRoute.mosques,
    ToolsFeature.qibla => AppRoute.qibla,
    ToolsFeature.prayerAlarms => AppRoute.prayerAlarms,
    ToolsFeature.prayerCalendar => AppRoute.prayerCalendar,
    ToolsFeature.occasions => AppRoute.occasions,
    ToolsFeature.tasbih => AppRoute.tasbih,
    ToolsFeature.teaching => AppRoute.teaching,
    ToolsFeature.arbaeen => AppRoute.arbaeen,
    ToolsFeature.video || ToolsFeature.mushafVideo => AppRoute.ayahVideo,
    ToolsFeature.listen => AppRoute.listen,
  };

  /// Opens the feature: a page over the tab, or, for a tab of the shell (the
  /// Listen tab), the tab itself.
  void open(BuildContext context) => switch (this) {
    ToolsFeature.listen => context.go(route.path),
    // Opens on the ayah being read, so the page alone is not enough.
    ToolsFeature.video => unawaited(openNewAyahVideo(context)),
    ToolsFeature.mushafVideo => unawaited(
      openNewAyahVideo(context, mushaf: true),
    ),
    _ => unawaited(context.push<void>(route.path)),
  };
}
