import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../settings/application/digits_provider.dart';
import '../application/downloads_providers.dart';

/// The way to the downloads, saying how far the one being fetched has come.
class DownloadsTile extends ConsumerWidget {
  /// Creates the tile.
  const DownloadsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final percent = ref.watch(
      downloadsProvider.select((s) {
        final state = s.value;
        final fraction = state?.progress[state.activeId]?.fraction;
        return fraction == null ? null : (fraction * 100).floor();
      }),
    );
    return AppTileCard(
      key: const ValueKey('downloads-tile'),
      icon: Icons.download_for_offline_outlined,
      title: l10n.dlTitle,
      subtitle: percent == null
          ? l10n.dlTileHint
          : l10n.dlTileActive(digits('$percent')),
      onTap: () =>
          GoRouter.maybeOf(context)?.push(AppRoute.listenDownloads.path),
    );
  }
}
