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
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_search_button.dart';
import '../../../core/widgets/app_tile_grid.dart';
import '../../adhkar/presentation/adhkar_now.dart';
import '../../adhkar/presentation/reminders_tile.dart';
import '../../rating/presentation/rating_prompt_card.dart';
import '../application/tools_feature_search.dart';
import '../domain/tools_feature.dart';
import '../domain/tools_section.dart';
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
    final shortcuts = <Widget>[
      for (final feature in ToolsFeature.shortcuts)
        if (features.has(feature.appFeature))
          _GridTile(
            key: ValueKey(feature),
            icon: feature.icon,
            label: feature.title(l10n),
            onTap: () => feature.open(context),
          ),
    ];
    final sections = <Widget>[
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
          if (shortcuts.isNotEmpty) ...[
            _Grid(shortcuts),
            const SizedBox(height: AppTokens.spaceSection),
          ],
          if (features.has(AppFeature.adhkar)) ...[
            const AdhkarNow(),
            const SizedBox(height: AppTokens.spaceSection),
          ],
          if (sections.isNotEmpty) _Grid(sections),
          if (features.has(AppFeature.reminders)) ...[
            const SizedBox(height: AppTokens.spaceSection),
            const RemindersTile(),
          ],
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
      columns: (size) {
        final most = size == WindowSize.compact ? (large ? 2 : 3) : 6;
        for (var across = most; across >= 2; across--) {
          if (tiles.length % across == 0) return across;
        }
        return most;
      },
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
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppTokens.spaceSmall,
        vertical: AppTokens.spaceMedium,
      ),
      onTap: onTap,
      child: Column(
        children: [
          AppIconBadge(icon),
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
