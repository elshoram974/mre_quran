import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/app_tile_grid.dart';
import '../../../core/widgets/empty_state.dart';
import '../application/adhkar_providers.dart';
import '../application/favorites_provider.dart';
import '../domain/adhkar_collection.dart';
import 'collection_card.dart';
import 'quick_access_row.dart';

/// What the adhkar and duas offer now, under the sections of the Tools tab:
/// the list the person is in the middle of, or the one for this time of day;
/// the lists people reach for most, one tap away; and the favourites. Each of
/// them may be an adhkar or a dua, so they sit on the tab, not in a section.
class AdhkarNow extends ConsumerWidget {
  /// Creates the block.
  const AdhkarNow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return ref
        .watch(adhkarCatalogProvider)
        .when(
          loading: () => const AppShimmer(
            child: Column(
              children: [
                SkeletonBox(height: 168, radius: AppTokens.radiusCard),
                SizedBox(height: AppTokens.spaceMedium),
                SkeletonBox(height: AppTokens.minTarget),
              ],
            ),
          ),
          error: (_, _) => EmptyState(
            icon: Icons.error_outline,
            title: l10n.adhkarLoadError,
            message: '',
            actionLabel: l10n.retry,
            onAction: () => ref.invalidate(adhkarCatalogProvider),
          ),
          data: (catalog) => _Now(catalog: catalog),
        );
  }
}

class _Now extends ConsumerWidget {
  const _Now({required this.catalog});

  final AdhkarCatalog catalog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final active = ref.watch(activeSessionProvider);
    // Only a change of the suggested collection rebuilds the block, not each
    // tick of the clock.
    final suggested = ref.watch(suggestedCollectionProvider);
    final featured = active ?? suggested;
    final starred = [
      for (final id
          in ref.watch(adhkarFavoritesProvider).value ?? const <String>[])
        if (catalog.byId(id) case final collection? when collection != featured)
          collection,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (featured != null) ...[
          AppSectionHeader(
            title: active != null ? l10n.adhkarResume : l10n.adhkarSuggested,
          ),
          CollectionCard(collection: featured, featured: true),
          const SizedBox(height: AppTokens.spaceMedium),
        ],
        QuickAccessRow(catalog: catalog, except: featured?.id),
        if (starred.isNotEmpty) ...[
          const SizedBox(height: AppTokens.spaceLarge),
          AppSectionHeader(title: l10n.adhkarFavorites),
          AppTileGrid(
            children: [
              for (final collection in starred)
                CollectionCard(
                  key: ValueKey(collection.id),
                  collection: collection,
                ),
            ],
          ),
        ],
      ],
    );
  }
}
