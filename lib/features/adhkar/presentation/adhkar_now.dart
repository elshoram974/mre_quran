import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/app_tile_grid.dart';
import '../../../core/widgets/empty_state.dart';
import '../../settings/application/digits_provider.dart';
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
          // The bundled lists come in a moment; the block sits under the
          // tab's sections, so it shows nothing until then and moves
          // nothing when it comes.
          loading: () => const SizedBox.shrink(),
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
    final single = ref.watch(favoriteDhikrsProvider).length;
    final digits = ref.watch(displayDigitsFormatterProvider);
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
        if (featured == null && catalog.collections.isNotEmpty) ...[
          AppSectionHeader(title: l10n.adhkarSuggested),
          const _AllDone(),
          const SizedBox(height: AppTokens.spaceMedium),
        ],
        QuickAccessRow(catalog: catalog, except: featured?.id),
        if (starred.isNotEmpty || single > 0) ...[
          const SizedBox(height: AppTokens.spaceLarge),
          AppSectionHeader(title: l10n.adhkarFavorites),
          if (single > 0) ...[
            AppTileCard(
              key: const ValueKey('favoriteDhikrs'),
              icon: Icons.star_rounded,
              title: l10n.adhkarFavoriteEntries,
              subtitle: l10n.adhkarFavoriteCount(single, digits('$single')),
              onTap: () => context.push(AppRoute.adhkarFavorites.path),
            ),
            const SizedBox(height: AppTokens.spaceSmall),
          ],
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

/// Shown in the suggestion's place once every list for today is finished.
class _AllDone extends StatelessWidget {
  const _AllDone();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
      child: Semantics(
        container: true,
        label: '${l10n.adhkarAllDoneToday}. ${l10n.adhkarAllDoneHint}',
        excludeSemantics: true,
        child: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: scheme.primary),
            const SizedBox(width: AppTokens.spaceMedium),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.adhkarAllDoneToday,
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(
                    l10n.adhkarAllDoneHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
