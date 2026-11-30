import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_search_button.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_tile_grid.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/empty_state.dart';
import '../../settings/application/digits_provider.dart';
import '../application/adhkar_providers.dart';
import '../application/favorites_provider.dart';
import '../application/reminders_provider.dart';
import '../domain/adhkar_collection.dart';
import '../../prayer/presentation/prayer_times_card.dart';
import 'collection_card.dart';
import 'group_card.dart';
import 'quick_access_row.dart';

/// The adhkar tab: search, the list for now, the favourites, the sections, and
/// the reminders.
class DuasPage extends ConsumerWidget {
  const DuasPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final catalog = ref.watch(adhkarCatalogProvider);
    return catalog.when(
      loading: () => const _Skeleton(),
      error: (_, _) => EmptyState(
        icon: Icons.error_outline,
        title: l10n.adhkarLoadError,
        message: '',
        actionLabel: l10n.retry,
        onAction: () => ref.invalidate(adhkarCatalogProvider),
      ),
      data: (data) => _Content(catalog: data),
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
          SkeletonBox(height: 52),
          SizedBox(height: 16),
          SkeletonBox(height: 168, radius: AppTokens.radiusCard),
          SizedBox(height: 12),
          SkeletonBox(height: 84, radius: AppTokens.radiusCard),
        ],
      ),
    ),
  );
}

class _Content extends ConsumerWidget {
  const _Content({required this.catalog});

  final AdhkarCatalog catalog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final active = ref.watch(activeSessionProvider);
    // Only a change of the suggested collection rebuilds the page, not each
    // tick of the clock.
    final suggested = ref.watch(suggestedCollectionProvider);
    final featured = active ?? suggested;
    final starred = [
      for (final id
          in ref.watch(adhkarFavoritesProvider).value ?? const <String>[])
        if (catalog.byId(id) case final collection? when collection != featured)
          collection,
    ];
    return ContentContainer(
      child: ListView(
        padding: pagePadding(context),
        children: [
          AppSearchButton(
            hint: l10n.adhkarSearchHint,
            onTap: () => context.push(AppRoute.adhkarSearch.path),
          ),
          const SizedBox(height: 12),
          QuickAccessRow(catalog: catalog, except: featured?.id),
          const SizedBox(height: 12),
          const PrayerTimesCard(),
          if (featured != null) ...[
            const SizedBox(height: 20),
            AppSectionHeader(
              title: active != null ? l10n.adhkarResume : l10n.adhkarSuggested,
            ),
            CollectionCard(collection: featured, featured: true),
          ],
          if (starred.isNotEmpty) ...[
            const SizedBox(height: 24),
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
          const SizedBox(height: 24),
          AppSectionHeader(title: l10n.adhkarSections),
          AppTileGrid(
            columns: AppTileGrid.tiles,
            children: [
              for (final group in catalog.groups)
                GroupCard(
                  group: group,
                  count: catalog.collectionsIn(group).length,
                ),
            ],
          ),
          const SizedBox(height: 24),
          const _RemindersTile(),
        ],
      ),
    );
  }
}

class _RemindersTile extends ConsumerWidget {
  const _RemindersTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final enabled = ref.watch(
      remindersProvider.select(
        (value) =>
            value.value?.values.where((setting) => setting.enabled).length ?? 0,
      ),
    );
    return AppTileCard(
      icon: enabled > 0
          ? Icons.notifications_active_outlined
          : Icons.notifications_none_outlined,
      title: l10n.adhkarReminders,
      subtitle: enabled > 0
          ? l10n.adhkarRemindersSome(digits(enabled))
          : l10n.adhkarRemindersNone,
      onTap: () => context.push(AppRoute.reminders.path),
    );
  }
}
