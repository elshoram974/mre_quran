import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_search_button.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/app_tile_grid.dart';
import '../../../core/widgets/empty_state.dart';
import '../../prayer/presentation/prayer_times_card.dart';
import '../application/adhkar_providers.dart';
import '../domain/adhkar_collection.dart';
import 'adhkar_section_text.dart';
import 'group_card.dart';

/// One section of the Tools tab, the adhkar or the duas: its own search and
/// its groups. The adhkar also show the next prayer, which the adhkar after
/// the prayer wait for.
class AdhkarSectionPage extends ConsumerWidget {
  /// Creates the page of [section].
  const AdhkarSectionPage({super.key, required this.section});

  /// The section shown.
  final AdhkarSection section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return AppPageScaffold(
      title: section.title(l10n),
      body: ref
          .watch(adhkarCatalogProvider)
          .when(
            loading: () => const _Skeleton(),
            error: (_, _) => EmptyState(
              icon: Icons.error_outline,
              title: l10n.adhkarLoadError,
              message: '',
              actionLabel: l10n.retry,
              onAction: () => ref.invalidate(adhkarCatalogProvider),
            ),
            data: (catalog) => _Content(catalog: catalog, section: section),
          ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Padding(
    padding: pagePadding(context),
    child: const AppShimmer(
      child: Column(
        children: [
          SkeletonBox(height: AppTokens.minTarget + AppTokens.spaceTiny),
          SizedBox(height: AppTokens.spaceLarge),
          SkeletonBox(height: 120, radius: AppTokens.radiusCard),
          SizedBox(height: AppTokens.spaceMedium),
          SkeletonBox(height: 120, radius: AppTokens.radiusCard),
        ],
      ),
    ),
  );
}

class _Content extends StatelessWidget {
  const _Content({required this.catalog, required this.section});

  final AdhkarCatalog catalog;
  final AdhkarSection section;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ContentContainer(
      child: ListView(
        padding: pagePadding(context),
        children: [
          AppSearchButton(
            hint: section.searchHint(l10n),
            // The section's own search, through its lists only.
            onTap: () => context.push(switch (section) {
              AdhkarSection.adhkar => AppRoute.toolsAdhkarSearch.path,
              AdhkarSection.duas => AppRoute.toolsDuasSearch.path,
            }),
          ),
          if (section == AdhkarSection.adhkar) ...[
            const SizedBox(height: AppTokens.spaceMedium),
            const PrayerTimesCard(),
          ],
          const SizedBox(height: AppTokens.spaceLarge),
          AppSectionHeader(title: l10n.adhkarSections),
          AppTileGrid(
            columns: AppTileGrid.tiles,
            children: [
              for (final group in catalog.groupsIn(section))
                GroupCard(
                  key: ValueKey(group.id),
                  group: group,
                  count: catalog.collectionsIn(group).length,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
