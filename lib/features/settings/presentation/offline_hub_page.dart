import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_tile_card.dart';

/// Everything kept on the phone to use without internet, one row for each
/// kind: the printed Mushaf, the tafsirs and the recitations.
class OfflineHubPage extends ConsumerWidget {
  /// Creates the page.
  const OfflineHubPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final features = ref.watch(featuresProvider);
    final tiles = [
      if (features.has(AppFeature.offlineMushaf))
        AppTileCard(
          icon: Icons.auto_stories_outlined,
          title: l10n.offlineHubMushaf,
          subtitle: l10n.settingsOfflineHint,
          onTap: () => context.push(AppRoute.settingsOffline.path),
        ),
      if (features.has(AppFeature.tafsir))
        AppTileCard(
          icon: Icons.menu_book_outlined,
          title: l10n.offlineHubTafsir,
          subtitle: l10n.offlineHubTafsirSubtitle,
          onTap: () => context.push(AppRoute.settingsTafsirDownloads.path),
        ),
      if (features.recites)
        AppTileCard(
          icon: Icons.library_music_outlined,
          title: l10n.recStorageTitle,
          subtitle: l10n.recStorageTileSubtitle,
          onTap: () => context.push(AppRoute.recitationStorage.path),
        ),
    ];
    return AppPageScaffold(
      title: l10n.offlineHubTitle,
      body: ContentContainer(
        child: ListView(
          padding: pagePadding(context),
          children: [
            for (final (index, tile) in tiles.indexed) ...[
              if (index > 0) const SizedBox(height: AppTokens.spaceMedium),
              tile,
            ],
          ],
        ),
      ),
    );
  }
}
