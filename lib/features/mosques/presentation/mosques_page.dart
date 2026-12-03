import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../prayer/application/prayer_provider.dart';
import '../../prayer/domain/prayer_times.dart';
import '../../prayer/presentation/location_problem_notice.dart';
import '../../prayer/presentation/prayer_no_place.dart';
import '../application/mosque_providers.dart';
import '../data/mosque_source.dart';
import '../domain/mosque.dart';
import 'mosque_labels.dart';
import 'mosque_sheet.dart';

/// The mosques nearest the person, nearest first, from OpenStreetMap's map.
///
/// The place is the one the prayer times use; the person can read it again
/// here. A tap on a mosque shows where it is and opens the way to it in
/// Google Maps. A mosque the map lacks can be reported (D-112).
class MosquesPage extends ConsumerStatefulWidget {
  /// Creates the page.
  const MosquesPage({super.key});

  @override
  ConsumerState<MosquesPage> createState() => _MosquesPageState();
}

class _MosquesPageState extends ConsumerState<MosquesPage> {
  PrayerResult _result = PrayerResult.ok;

  Future<void> _locate() async {
    final result = await ref.read(prayerProvider.notifier).locate();
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final prayer = ref.watch(prayerProvider);
    final place = prayer.value?.place;
    final locating = ref.watch(prayerLocatingProvider);
    final nearby = place == null
        ? null
        : ref.watch(nearbyMosquesProvider((place.latitude, place.longitude)));
    final Widget body;
    if (prayer.hasError) {
      body = EmptyState(
        icon: Icons.error_outline,
        title: l10n.adhkarLoadError,
        message: '',
        actionLabel: l10n.retry,
        onAction: () => ref.invalidate(prayerProvider),
      );
    } else if (prayer.hasValue && place == null) {
      body = ContentContainer(
        child: Center(
          child: SingleChildScrollView(
            padding: pagePadding(context),
            child: PrayerNoPlace(
              denied: _result == PrayerResult.locationDenied,
              onLocate: _locate,
              onChooseMap: () =>
                  context.push(AppRoute.prayerLocationPicker.path),
            ),
          ),
        ),
      );
    } else if (place == null || nearby == null) {
      body = const SizedBox.shrink();
    } else {
      body = _Mosques(
        place: place,
        nearby: nearby,
        locating: locating,
        locateFailed: _result == PrayerResult.locationDenied,
        onLocate: _locate,
      );
    }
    return AppPageScaffold(
      title: l10n.mosquesTitle,
      loading: prayer.isLoading || (nearby?.isLoading ?? false) || locating,
      body: body,
    );
  }
}

class _Mosques extends ConsumerWidget {
  const _Mosques({
    required this.place,
    required this.nearby,
    required this.locating,
    required this.locateFailed,
    required this.onLocate,
  });

  final PrayerPlace place;
  final AsyncValue<NearbyMosques> nearby;
  final bool locating;
  final bool locateFailed;
  final VoidCallback onLocate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final found = nearby.value;
    final error = nearby.error;
    void retry() => ref.invalidate(
      nearbyMosquesProvider((place.latitude, place.longitude)),
    );
    return ContentContainer(
      child: ListView(
        padding: pagePadding(context),
        children: [
          AppNotice(l10n.mosquesPrivacyNote, icon: Icons.info_outline),
          const SizedBox(height: AppTokens.spaceMedium),
          _PlaceRow(place: place, locating: locating, onLocate: onLocate),
          if (locateFailed) ...[
            const SizedBox(height: AppTokens.spaceSmall),
            LocationProblemNotice(fallback: l10n.adhkarLocationDenied),
          ],
          const SizedBox(height: AppTokens.spaceLarge),
          if (error != null && found == null)
            EmptyState(
              icon: Icons.cloud_off_outlined,
              title: l10n.mosquesLoadError,
              message: error is MosqueSourceException && error.offline
                  ? l10n.mosquesOffline
                  : l10n.mosquesServerBusy,
              actionLabel: l10n.retry,
              onAction: retry,
            )
          else if (found != null && found.mosques.isEmpty)
            EmptyState(
              icon: Icons.location_off_outlined,
              title: l10n.mosquesNoneTitle,
              message: l10n.mosquesNoneBody(
                mosqueDistance(context, ref, found.radius.toDouble()),
              ),
            )
          else if (found != null)
            for (final mosque in found.mosques) ...[
              _MosqueTile(mosque: mosque, nearby: found),
              const SizedBox(height: AppTokens.spaceSmall),
            ],
          if (found != null || error != null) ...[
            const SizedBox(height: AppTokens.spaceMedium),
            AppTileCard(
              icon: Icons.add_location_alt_outlined,
              title: l10n.mosqueAddTitle,
              subtitle: l10n.mosqueAddTileSubtitle,
              onTap: () => context.push(AppRoute.mosqueAdd.path),
            ),
            const SizedBox(height: AppTokens.spaceMedium),
            Text(
              l10n.mosquesAttribution,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Where the mosques are looked for around, and a button that reads the
/// phone's place again.
class _PlaceRow extends StatelessWidget {
  const _PlaceRow({
    required this.place,
    required this.locating,
    required this.onLocate,
  });

  final PrayerPlace place;
  final bool locating;
  final VoidCallback onLocate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final name = place.name;
    return Row(
      children: [
        Icon(
          Icons.my_location,
          size: AppTokens.iconInButton,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(width: AppTokens.spaceSmall),
        Expanded(
          child: Text(
            name == null ? l10n.mosquesNearYou : l10n.mosquesNear(name),
            style: theme.textTheme.titleSmall,
          ),
        ),
        const SizedBox(width: AppTokens.spaceSmall),
        if (locating)
          const LocatingIndicator()
        else
          TextButton(onPressed: onLocate, child: Text(l10n.mosquesLocate)),
      ],
    );
  }
}

/// One mosque: its name, how far it is, and where.
class _MosqueTile extends ConsumerWidget {
  const _MosqueTile({required this.mosque, required this.nearby});

  final Mosque mosque;
  final NearbyMosques nearby;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final distance = mosqueDistance(context, ref, nearby.metresTo(mosque));
    final address = mosque.address;
    return AppTileCard(
      icon: Icons.mosque_outlined,
      title: mosqueName(context, mosque),
      subtitle: address == null ? distance : '$distance · $address',
      onTap: () => MosqueSheet.show(context, mosque: mosque, nearby: nearby),
    );
  }
}
