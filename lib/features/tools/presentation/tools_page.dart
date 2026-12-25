import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_search_button.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_tile_grid.dart';
import '../../adhkar/presentation/adhkar_now.dart';
import '../../adhkar/presentation/reminders_tile.dart';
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
    final scheme = Theme.of(context).colorScheme;
    // One colour for each heading, so a tile is found by its group too.
    final prayer = ToolTint(
      paper: scheme.tertiaryContainer,
      ink: scheme.onTertiaryContainer,
      accent: scheme.tertiary,
    );
    final dhikr = ToolTint(
      paper: scheme.primaryContainer,
      ink: scheme.onPrimaryContainer,
      accent: scheme.primary,
    );
    final learning = ToolTint(
      paper: scheme.secondaryContainer,
      ink: scheme.onSecondaryContainer,
      accent: scheme.secondary,
    );
    Widget? feature(ToolsFeature it, ToolPicture picture, ToolTint tint) =>
        features.has(it.appFeature)
        ? _GridTile(
            key: ValueKey(it),
            picture: picture,
            tint: tint,
            label: it.title(l10n),
            onTap: () => it.open(context),
          )
        : null;
    Widget? section(ToolsSection it, ToolPicture picture, ToolTint tint) =>
        it.allowedBy(features)
        ? _GridTile(
            key: ValueKey(it),
            picture: picture,
            tint: tint,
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
          feature(ToolsFeature.mosques, ToolPicture.mosques, prayer),
          feature(ToolsFeature.qibla, ToolPicture.qibla, prayer),
          feature(ToolsFeature.prayerAlarms, ToolPicture.alarms, prayer),
          feature(ToolsFeature.prayerCalendar, ToolPicture.calendar, prayer),
          section(ToolsSection.prayer, ToolPicture.prayer, prayer),
        ],
      ),
      (
        l10n.toolsGroupDhikr,
        [
          section(ToolsSection.adhkar, ToolPicture.adhkar, dhikr),
          section(ToolsSection.duas, ToolPicture.duas, dhikr),
          feature(ToolsFeature.tasbih, ToolPicture.tasbih, dhikr),
        ],
      ),
      (
        l10n.toolsGroupLearn,
        [
          feature(ToolsFeature.teaching, ToolPicture.teaching, learning),
          feature(ToolsFeature.arbaeen, ToolPicture.arbaeen, learning),
          feature(ToolsFeature.occasions, ToolPicture.occasions, learning),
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

/// A tile of a grid: an icon over a name, the whole of it a button.
class _GridTile extends StatelessWidget {
  const _GridTile({
    super.key,
    required this.picture,
    required this.tint,
    required this.label,
    required this.onTap,
  });

  final ToolPicture picture;
  final ToolTint tint;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    // The node replaces its children's semantics, so it carries the tap.
    onTap: onTap,
    excludeSemantics: true,
    child: AppCard(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppTokens.spaceSmall,
        vertical: AppTokens.spaceMedium,
      ),
      onTap: onTap,
      child: Column(
        children: [
          ToolArt(picture, tint: tint, size: AppTokens.badgeLarge),
          const SizedBox(height: AppTokens.spaceSmall),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ],
      ),
    ),
  );
}
