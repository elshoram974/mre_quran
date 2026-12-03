import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_search_button.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/app_tile_grid.dart';
import '../../adhkar/presentation/adhkar_now.dart';
import '../../adhkar/presentation/reminders_tile.dart';
import '../application/tools_feature_search.dart';
import '../domain/tools_feature.dart';
import '../domain/tools_section.dart';
import 'tools_feature_view.dart';
import 'tools_section_view.dart';

/// The Tools tab: a search through every section, the sections as tiles (the
/// prayer guide, the adhkar, the duas), what the adhkar offer now, the
/// reminders, and the features (the nearest mosques, the Qibla, the prayer
/// alarms).
class ToolsPage extends StatelessWidget {
  /// Creates the tab.
  const ToolsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ContentContainer(
      child: ListView(
        padding: pagePadding(context),
        children: [
          AppSearchButton(
            hint: l10n.toolsSearchHint,
            onTap: () => context.push(AppRoute.toolsSearch.path),
          ),
          const SizedBox(height: AppTokens.spaceLarge),
          // Two across on a phone, the odd one first and across the row.
          AppTileGrid(
            columns: AppTileGrid.tiles,
            spreadShortRow: true,
            children: [
              for (final section in ToolsSection.pages)
                _SectionTile(key: ValueKey(section), section: section),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSection),
          const AdhkarNow(),
          const SizedBox(height: AppTokens.spaceSection),
          const RemindersTile(),
          const SizedBox(height: AppTokens.spaceSection),
          AppSectionHeader(title: ToolsSection.features.label(l10n)),
          for (final (index, feature) in ToolsFeature.values.indexed) ...[
            if (index > 0) const SizedBox(height: AppTokens.spaceMedium),
            _FeatureTile(key: ValueKey(feature), feature: feature),
          ],
        ],
      ),
    );
  }
}

/// A row that opens one feature.
class _FeatureTile extends StatelessWidget {
  const _FeatureTile({super.key, required this.feature});

  final ToolsFeature feature;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppTileCard(
      icon: feature.icon,
      title: feature.title(l10n),
      subtitle: feature.subtitle(l10n),
      onTap: () => context.push(feature.route.path),
    );
  }
}

/// A large tile that opens one section.
class _SectionTile extends StatelessWidget {
  const _SectionTile({super.key, required this.section});

  final ToolsSection section;

  @override
  Widget build(BuildContext context) {
    final label = section.label(context.l10n);
    void open() => context.push(section.route.path);
    return Semantics(
      button: true,
      label: label,
      // The node replaces its children's semantics, so it carries the tap.
      onTap: open,
      excludeSemantics: true,
      child: AppCard(
        padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
        onTap: open,
        child: Column(
          children: [
            AppIconBadge(section.icon, size: AppIconBadgeSize.large),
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
}
