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
    final catalog = ref.watch(adhkarCatalogProvider);
    // Drawn at once: the search, the next prayer and the heading need nothing
    // from the bundled catalogue; its groups fill in under them when read.
    return AppPageScaffold(
      title: section.title(l10n),
      loading: catalog.isLoading && !catalog.hasValue,
      body: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppTokens.motionMedium,
        child: catalog.hasError && !catalog.hasValue
            ? EmptyState(
                key: const ValueKey(#error),
                icon: Icons.error_outline,
                title: l10n.adhkarLoadError,
                message: '',
                actionLabel: l10n.retry,
                onAction: () => ref.invalidate(adhkarCatalogProvider),
              )
            : _Content(
                key: const ValueKey(#page),
                catalog: catalog.value,
                section: section,
              ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({super.key, required this.catalog, required this.section});

  /// The lists, or null while they are read.
  final AdhkarCatalog? catalog;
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
            equalHeights: true,
            children: [
              if (catalog case final catalog?)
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
