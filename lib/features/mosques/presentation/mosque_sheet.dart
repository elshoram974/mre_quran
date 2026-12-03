import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/links/link_opener.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../domain/mosque.dart';
import 'mosque_labels.dart';

/// Where a mosque is: its name, how far, its address, and the way to it in
/// Google Maps, on foot or by car, or the place itself on the map.
class MosqueSheet extends ConsumerWidget {
  /// Creates the sheet for [mosque], one of [nearby].
  const MosqueSheet({super.key, required this.mosque, required this.nearby});

  /// The mosque.
  final Mosque mosque;

  /// The search it came from, which knows how far it is.
  final NearbyMosques nearby;

  /// Shows the sheet for [mosque].
  static Future<void> show(
    BuildContext context, {
    required Mosque mosque,
    required NearbyMosques nearby,
  }) => AppSheet.show<void>(
    context: context,
    builder: (context) => MosqueSheet(mosque: mosque, nearby: nearby),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final address = mosque.address;
    final distance = mosqueDistance(context, ref, nearby.metresTo(mosque));
    void open(Uri uri) => openLinkOrSay(context, ref, uri);
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        AppTokens.spaceTiny,
        AppTokens.gutterCompact,
        MediaQuery.paddingOf(context).bottom + AppTokens.gutterWide,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(mosqueName(context, mosque), style: theme.textTheme.titleLarge),
          const SizedBox(height: AppTokens.spaceSmall),
          Text(
            l10n.mosqueAway(distance),
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          if (address != null) ...[
            const SizedBox(height: AppTokens.spaceTiny),
            Text(
              address,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: AppTokens.spaceLarge),
          FilledButton.icon(
            onPressed: () => open(
              AppConfig.directions(
                mosque.latitude,
                mosque.longitude,
                driving: false,
              ),
            ),
            icon: const Icon(Icons.directions_walk),
            label: Text(l10n.mosqueWalk),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          FilledButton.tonalIcon(
            onPressed: () => open(
              AppConfig.directions(
                mosque.latitude,
                mosque.longitude,
                driving: true,
              ),
            ),
            icon: const Icon(Icons.directions_car_outlined),
            label: Text(l10n.mosqueDrive),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          OutlinedButton.icon(
            onPressed: () =>
                open(AppConfig.mapAt(mosque.latitude, mosque.longitude)),
            icon: const Icon(Icons.map_outlined),
            label: Text(l10n.mosqueOnMap),
          ),
        ],
      ),
    );
  }
}
