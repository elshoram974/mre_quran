import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_fold_header.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_directional_icon.dart';
import '../../../core/widgets/app_group_card.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_search_button.dart';
import '../../../core/widgets/app_tile_grid.dart';
import '../../adhkar/presentation/adhkar_now.dart';
import '../../adhkar/presentation/reminders_tile.dart';
import '../../rating/presentation/rating_prompt_card.dart';
import '../../settings/application/settings_provider.dart';
import '../application/tools_feature_search.dart';
import '../domain/tools_feature.dart';
import '../domain/tools_section.dart';
import 'tools_feature_view.dart';
import 'tools_section_view.dart';

/// The Tools tab: a search through every section, what the adhkar offer now
/// (first, as it is what people come for), the sections as tiles (the prayer
/// guide, the adhkar, the duas, and the children's lessons and the forty hadith
/// beside them, so no one has to look for them), the features under them (the nearest
/// mosques, the Qibla, the prayer alarms, the prayer calendar), which fold
/// away, and the reminders.
class ToolsPage extends ConsumerWidget {
  /// Creates the tab.
  const ToolsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final features = ref.watch(featuresProvider);
    final tiles = <Widget>[
      for (final section in ToolsSection.pages)
        if (section.allowedBy(features))
          _GridTile(
            key: ValueKey(section),
            icon: section.icon,
            label: section.label(l10n),
            onTap: () => context.push(section.route.path),
          ),
      for (final feature in ToolsFeature.tiled)
        if (features.has(feature.appFeature))
          _GridTile(
            key: ValueKey(feature),
            icon: feature.icon,
            label: feature.title(l10n),
            onTap: () => feature.open(context),
          ),
    ];
    return ContentContainer(
      child: ListView(
        padding: pagePadding(context),
        children: [
          // Asks to be rated now and then, here where it is calm; nothing
          // while it is not due.
          const RatingPromptCard(),
          AppSearchButton(
            hint: l10n.toolsSearchHint,
            onTap: () => context.push(AppRoute.toolsSearch.path),
          ),
          const SizedBox(height: AppTokens.spaceLarge),
          // What to read now leads the tab, under the search.
          if (features.has(AppFeature.adhkar)) ...[
            const AdhkarNow(),
            const SizedBox(height: AppTokens.spaceSection),
          ],
          // Two across on a phone, an odd one first and across the row. However
          // many features are on, the tiles make a block, and with none there
          // is no grid and no gap where it was.
          if (tiles.isNotEmpty) ...[
            AppTileGrid(
              columns: AppTileGrid.forCount(tiles.length),
              spreadShortRow: true,
              equalHeights: true,
              children: tiles,
            ),
            const SizedBox(height: AppTokens.spaceLarge),
          ],
          if (ToolsFeature.folded.any((f) => features.has(f.appFeature)))
            const _Features(),
          if (features.has(AppFeature.reminders)) ...[
            const SizedBox(height: AppTokens.spaceSection),
            const RemindersTile(),
          ],
        ],
      ),
    );
  }
}

/// The features under the sections, folded under their heading when the
/// person folds them; the choice is saved.
class _Features extends ConsumerWidget {
  const _Features();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final open = ref.watch(
      settingsProvider.select(
        (settings) => settings.value?.toolsFeaturesOpen ?? true,
      ),
    );
    final still = MediaQuery.disableAnimationsOf(context);
    void toggle() {
      final settings = ref.read(settingsProvider).value;
      if (settings == null) return;
      ref
          .read(settingsProvider.notifier)
          .save(settings.copyWith(toolsFeaturesOpen: !open));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppFoldHeader(
          key: const ValueKey('toolsFeaturesHeader'),
          title: ToolsSection.features.label(l10n),
          open: open,
          onToggle: toggle,
        ),
        AnimatedSize(
          duration: still ? Duration.zero : AppTokens.motionMedium,
          alignment: AlignmentDirectional.topCenter,
          child: open
              ? const Padding(
                  padding: EdgeInsetsDirectional.only(
                    top: AppTokens.spaceSmall,
                  ),
                  child: _FeatureList(),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// The folded features, rows of one card rather than a card each, so they
/// read as one list under the large tiles.
class _FeatureList extends ConsumerWidget {
  const _FeatureList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final features = ref.watch(featuresProvider);
    return AppGroupCard(
      children: [
        for (final feature in ToolsFeature.folded)
          if (features.has(feature.appFeature))
            ListTile(
              key: ValueKey(feature),
              minTileHeight: AppTokens.minTarget,
              leading: AppIconBadge(feature.icon, size: AppIconBadgeSize.small),
              title: Text(feature.title(l10n)),
              subtitle: Text(feature.subtitle(l10n)),
              trailing: const AppForwardChevron(),
              onTap: () => feature.open(context),
            ),
      ],
    );
  }
}

/// A large tile of the grid: an icon over a name, the whole of it a button.
class _GridTile extends StatelessWidget {
  const _GridTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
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
      padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
      onTap: onTap,
      child: Column(
        children: [
          AppIconBadge(icon, size: AppIconBadgeSize.large),
          const SizedBox(height: AppTokens.spaceMedium),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    ),
  );
}
