import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_search_button.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_art_tile.dart';
import '../../../core/widgets/app_tile_grid.dart';
import '../../adhkar/presentation/adhkar_now.dart';
import '../../adhkar/presentation/reminders_tile.dart';
import '../../ayah_video/application/ayah_video_providers.dart';
import '../../rating/presentation/rating_prompt_card.dart';
import '../application/tools_feature_search.dart';
import '../domain/tools_feature.dart';
import '../domain/tools_section.dart';
import 'tool_art.dart';
import 'tools_feature_view.dart';
import 'tools_section_view.dart';

/// The Tools tab: a search through every section; the features at once under
/// it (the nearest mosques, the Qibla, the prayer alarms and the rest), one
/// touch away with nothing to unfold; what the adhkar offer now; the sections
/// (the prayer guide, the adhkar, the duas, and the tasbih, the children's
/// lessons and the forty hadith beside them); and the reminders (D-250).
class ToolsPage extends ConsumerWidget {
  /// Creates the tab.
  const ToolsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final features = ref.watch(featuresProvider);
    final videos = ref.watch(videoSupportedProvider).value ?? false;
    Widget? feature(ToolsFeature it, ToolPicture picture) =>
        features.has(it.appFeature)
        ? AppArtTile(
            key: ValueKey(it),
            asset: picture.asset,
            draw: picture.draw,
            label: it.title(l10n),
            onTap: () => it.open(context),
          )
        : null;
    Widget? section(ToolsSection it, ToolPicture picture) =>
        it.allowedBy(features)
        ? AppArtTile(
            key: ValueKey(it),
            asset: picture.asset,
            draw: picture.draw,
            label: it.label(l10n),
            onTap: () => context.push(it.route.path),
          )
        : null;
    // By what the person comes for, the most wanted first. Listening is not
    // here: it has a tab of its own.
    final groups = <(String, List<Widget?>)>[
      (
        l10n.toolsGroupPrayer,
        [
          feature(ToolsFeature.mosques, ToolPicture.mosques),
          feature(ToolsFeature.qibla, ToolPicture.qibla),
          feature(ToolsFeature.prayerAlarms, ToolPicture.alarms),
          feature(ToolsFeature.prayerCalendar, ToolPicture.calendar),
          section(ToolsSection.prayer, ToolPicture.prayer),
        ],
      ),
      (
        l10n.toolsGroupDhikr,
        [
          section(ToolsSection.adhkar, ToolPicture.adhkar),
          section(ToolsSection.duas, ToolPicture.duas),
          feature(ToolsFeature.tasbih, ToolPicture.tasbih),
        ],
      ),
      (
        l10n.toolsGroupLearn,
        [
          feature(ToolsFeature.teaching, ToolPicture.teaching),
          feature(ToolsFeature.arbaeen, ToolPicture.arbaeen),
          feature(ToolsFeature.occasions, ToolPicture.occasions),
          if (videos) ...[
            feature(ToolsFeature.video, ToolPicture.video),
            feature(ToolsFeature.mushafVideo, ToolPicture.mushaf),
          ],
        ],
      ),
    ];
    return ContentContainer(
      child: ListView(
        padding: pagePadding(context),
        children: [
          AppSearchButton(
            hint: l10n.toolsSearchHint,
            onTap: () => context.push(AppRoute.toolsSearch.path),
          ),
          const SizedBox(height: AppTokens.spaceLarge),
          if (features.has(AppFeature.adhkar)) ...[
            const AdhkarNow(),
            const SizedBox(height: AppTokens.spaceSection),
          ],
          // Asks to be rated now and then, here where it is calm; nothing
          // while it is not due.
          const RatingPromptCard(),
          for (final (title, all) in groups)
            if (all.nonNulls.toList() case final tiles
                when tiles.isNotEmpty) ...[
              AppSectionHeader(title: title),
              _Grid(tiles),
              const SizedBox(height: AppTokens.spaceSection),
            ],
          if (features.has(AppFeature.reminders)) const RemindersTile(),
        ],
      ),
    );
  }
}

/// Tiles three across on a phone (two with large text), six where there is
/// room. However many are on, the rows are full.
class _Grid extends StatelessWidget {
  const _Grid(this.tiles);

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    final large =
        MediaQuery.textScalerOf(context).scale(1) > AppTokens.largeTextScale;
    return AppTileGrid(
      columns: AppTileGrid.forCount(
        tiles.length,
        (size) => size == WindowSize.compact ? (large ? 2 : 3) : 6,
      ),
      spreadShortRow: true,
      equalHeights: true,
      children: tiles,
    );
  }
}
