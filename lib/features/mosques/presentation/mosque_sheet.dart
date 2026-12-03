import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/links/link_opener.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../settings/application/digits_provider.dart';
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
          const SizedBox(height: AppTokens.spaceMedium),
          _Details(mosque: mosque, open: open),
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
          const SizedBox(height: AppTokens.spaceSmall),
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              context.push(AppRoute.mosqueAdd.path, extra: mosque);
            },
            icon: const Icon(Icons.edit_note_outlined),
            label: Text(l10n.mosqueDetailsAdd),
          ),
        ],
      ),
    );
  }
}

/// What the map says of a mosque: its facilities, its hours, how many it
/// holds, and how to reach it; or that it says nothing yet.
class _Details extends ConsumerWidget {
  const _Details({required this.mosque, required this.open});

  final Mosque mosque;
  final void Function(Uri uri) open;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    if (!mosque.hasDetails) return Text(l10n.mosqueNoDetails, style: muted);
    final phone = mosque.phone;
    final website = mosque.website;
    final hours = mosque.openingHours;
    final capacity = mosque.capacity;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (mosque.facilities.isNotEmpty)
          Wrap(
            spacing: AppTokens.spaceSmall,
            runSpacing: AppTokens.spaceSmall,
            children: [
              for (final MapEntry(key: facility, value: has)
                  in mosque.facilities.entries)
                Chip(
                  avatar: Icon(
                    has ? Icons.check_circle_outline : Icons.cancel_outlined,
                    size: AppTokens.iconSmall,
                    color: has
                        ? theme.colorScheme.primary
                        : theme.colorScheme.error,
                  ),
                  label: Text(
                    has
                        ? mosqueFacilityName(l10n, facility)
                        : l10n.mosqueFacilityMissing(
                            mosqueFacilityName(l10n, facility),
                          ),
                  ),
                ),
            ],
          ),
        if (hours != null) _Line(Icons.schedule, hours),
        if (capacity != null)
          _Line(Icons.groups_outlined, l10n.mosqueCapacity(digits(capacity))),
        if (phone != null)
          _Line(
            Icons.call_outlined,
            phone,
            onTap: () => open(Uri(scheme: 'tel', path: phone)),
          ),
        if (website != null)
          _Line(
            Icons.language,
            website,
            onTap: () => open(
              Uri.parse(
                website.startsWith('http') ? website : 'https://$website',
              ),
            ),
          ),
      ],
    );
  }
}

/// One fact about a mosque, with its glyph; a link when [onTap] is given.
class _Line extends StatelessWidget {
  const _Line(this.icon, this.text, {this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.radiusField),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppTokens.minTarget),
        child: Row(
          children: [
            Icon(icon, size: AppTokens.iconInButton, color: scheme.primary),
            const SizedBox(width: AppTokens.spaceSmall),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: onTap == null ? null : scheme.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
