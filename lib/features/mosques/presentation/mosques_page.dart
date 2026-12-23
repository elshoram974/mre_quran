import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/links/link_opener.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/maps/google_storage.dart' show PlaceSource;
import '../../../core/maps/map_services.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_late.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/app_tag.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../prayer/application/prayer_provider.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/application/settings_provider.dart';
import '../../prayer/domain/prayer_times.dart';
import '../../prayer/presentation/location_problem_notice.dart';
import '../../prayer/presentation/prayer_no_place.dart';
import '../application/mosque_providers.dart';
import '../data/mosque_source.dart';
import '../domain/mosque.dart';
import 'mosque_attribution.dart';
import 'mosque_labels.dart';
import 'mosque_sheet.dart';
import '../../permissions/presentation/permission_warning.dart';

/// The mosques nearest the person, nearest first: from OpenStreetMap's map,
/// and where the app draws Google's map from Google Maps too (D-142).
///
/// The search is around the prayer place. The person can look around where
/// they are now instead (D-192), or around a place picked on the map (D-196);
/// both are named and neither is saved, so the adhan's place never moves from
/// here. A tap on a mosque shows where it is and opens the way to
/// it in Google Maps. A mosque the map lacks can be reported (D-112).
class MosquesPage extends ConsumerStatefulWidget {
  /// Creates the page.
  const MosquesPage({super.key});

  @override
  ConsumerState<MosquesPage> createState() => _MosquesPageState();
}

class _MosquesPageState extends ConsumerState<MosquesPage> {
  PrayerResult _result = PrayerResult.ok;

  Future<void> _locate() async {
    final read = await ref.read(mosqueHereProvider.notifier).read();
    if (!mounted) return;
    setState(
      () => _result = read ? PrayerResult.ok : PrayerResult.locationDenied,
    );
    if (!read) await warnLocation(context, ref, retry: _locate);
  }

  /// Opens the map at [from], the place now searched around, and searches
  /// around what is picked there.
  Future<void> _chooseOnMap(PrayerPlace? from) async {
    final chosen = await context.push<PrayerPlace>(
      AppRoute.mosquePlace.path,
      extra: from,
    );
    if (chosen == null || !mounted) return;
    ref.read(mosqueHereProvider.notifier).choose(chosen);
    setState(() => _result = PrayerResult.ok);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final prayer = ref.watch(prayerProvider);
    final here = ref.watch(mosqueHereProvider);
    final place = here ?? prayer.value?.place;
    final locating = ref.watch(prayerLocatingProvider);
    final radius = ref.watch(mosqueRadiusProvider);
    final search = place == null
        ? null
        : (
            latitude: place.latitude,
            longitude: place.longitude,
            radius: radius,
          );
    final nearby = search == null
        ? null
        : ref.watch(nearbyMosquesProvider(search));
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
        child: PrayerNoPlace(
          title: l10n.mosquesNoPlaceTitle,
          message: l10n.mosquesNoPlaceBody,
          denied: _result == PrayerResult.locationDenied,
          onLocate: _locate,
          onChooseMap: () => _chooseOnMap(null),
        ),
      );
    } else if (place == null || nearby == null || search == null) {
      body = const SizedBox.shrink();
    } else {
      body = _Mosques(
        place: place,
        elsewhere: here != null,
        search: search,
        nearby: nearby,
        locating: locating,
        locateFailed: _result == PrayerResult.locationDenied,
        onLocate: _locate,
        onChooseMap: () => _chooseOnMap(place),
      );
    }
    return AppPageScaffold(
      title: l10n.mosquesTitle,
      loading:
          prayer.isLoading ||
          (nearby?.isLoading ?? false) ||
          // One source is listed and the other still awaited.
          nearby?.value?.complete == false ||
          locating,
      body: body,
    );
  }
}

class _Mosques extends ConsumerWidget {
  const _Mosques({
    required this.place,
    required this.elsewhere,
    required this.search,
    required this.nearby,
    required this.locating,
    required this.locateFailed,
    required this.onLocate,
    required this.onChooseMap,
  });

  final PrayerPlace place;

  /// Whether [place] was asked for here, instead of the saved one.
  final bool elsewhere;
  final MosqueSearch search;
  final AsyncValue<NearbyMosques> nearby;
  final bool locating;
  final bool locateFailed;
  final VoidCallback onLocate;
  final VoidCallback onChooseMap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final found = nearby.value;
    final error = nearby.error;
    // Whether the search asks Google too, which the privacy note says.
    final google = ref.watch(googleMapsAvailableProvider).value ?? false;
    final namedByGoogle =
        place.name != null && place.nameSource == PlaceSource.google;
    void retry() => ref.invalidate(nearbyMosquesProvider(search));
    // Asked for the radius the search settles on, not for one still growing.
    final notes = found == null || !found.complete
        ? const <MapNote>[]
        : ref
                  .watch(
                    mosqueNotesProvider((
                      latitude: found.latitude,
                      longitude: found.longitude,
                      radius: found.radius,
                    )),
                  )
                  .value ??
              const <MapNote>[];
    return ContentContainer(
      child: ListView(
        padding: pagePadding(context),
        children: [
          _PlaceCard(
            place: place,
            elsewhere: elsewhere,
            radius: search.radius,
            found: found,
            locating: locating,
            onLocate: onLocate,
            onChooseMap: onChooseMap,
          ),
          if (locateFailed) ...[
            const SizedBox(height: AppTokens.spaceSmall),
            LocationProblemNotice(fallback: l10n.adhkarLocationDenied),
          ],
          const SizedBox(height: AppTokens.spaceMedium),
          if (ref.watch(featuresProvider).has(AppFeature.mosqueReports))
            AppTileCard(
              icon: Icons.add_location_alt_outlined,
              title: l10n.mosqueAddTitle,
              subtitle: l10n.mosqueAddTileSubtitle,
              onTap: () => context.push(AppRoute.mosqueAdd.path),
            ),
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
          else if (found == null)
            const _MosquesSkeleton()
          else if (found.mosques.isEmpty)
            EmptyState(
              icon: Icons.location_off_outlined,
              title: l10n.mosquesNoneTitle,
              message: l10n.mosquesNoneBody(
                mosqueDistance(context, ref, found.radius.toDouble()),
              ),
            )
          else ...[
            for (final mosque in found.mosques) ...[
              _MosqueTile(mosque: mosque, nearby: found),
              const SizedBox(height: AppTokens.spaceSmall),
            ],
          ],
          // One line for every source on the page: the mosques', and the
          // place name's where Google gave it.
          if (found != null || error != null || namedByGoogle) ...[
            const SizedBox(height: AppTokens.spaceMedium),
            Center(
              child: MosqueAttribution(
                mosques: found?.mosques ?? const [],
                google: namedByGoogle,
                openStreetMap:
                    (place.name != null &&
                        place.nameSource == PlaceSource.openStreetMap) ||
                    found == null ||
                    found.mosques.isEmpty ||
                    notes.isNotEmpty ||
                    found.mosques.any((mosque) => mosque.onOpenStreetMap),
                copyright: true,
              ),
            ),
          ],
          if (found != null && notes.isNotEmpty) ...[
            const SizedBox(height: AppTokens.spaceLarge),
            AppSectionHeader(
              title: l10n.mosqueNotesTitle,
              subtitle: l10n.mosqueNotesHint,
            ),
            for (final note in notes) ...[
              _NoteTile(note: note, nearby: found),
              const SizedBox(height: AppTokens.spaceSmall),
            ],
          ],
          if (found != null || error != null) ...[
            const SizedBox(height: AppTokens.spaceMedium),
            AppNotice(
              google ? l10n.mosquesPrivacyNoteGoogle : l10n.mosquesPrivacyNote,
              icon: Icons.info_outline,
            ),
          ],
        ],
      ),
    );
  }
}

/// Rows in the shape of the mosques' tiles while they are searched for: how
/// many there will be is not known until they come.
class _MosquesSkeleton extends StatelessWidget {
  const _MosquesSkeleton();

  @override
  Widget build(BuildContext context) => AppLate(
    child: AppShimmer(
      child: Column(
        children: [
          for (var i = 0; i < 4; i++) ...[
            const SkeletonBox(
              height: AppTokens.skeletonTile,
              radius: AppTokens.radiusCard,
            ),
            const SizedBox(height: AppTokens.spaceSmall),
          ],
        ],
      ),
    ),
  );
}

/// Where the mosques are looked for around, the two ways to change it (the
/// phone's place, read only on a tap, or a place picked on the map), how far
/// the search goes, and what it found.
class _PlaceCard extends ConsumerWidget {
  const _PlaceCard({
    required this.place,
    required this.elsewhere,
    required this.radius,
    required this.found,
    required this.locating,
    required this.onLocate,
    required this.onChooseMap,
  });

  final PrayerPlace place;
  final bool elsewhere;
  final int radius;
  final NearbyMosques? found;
  final bool locating;
  final VoidCallback onLocate;
  final VoidCallback onChooseMap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final name = place.name;
    final result = found;
    return AppCard(
      padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const AppIconBadge(Icons.my_location, emphasized: true),
              const SizedBox(width: AppTokens.spaceMedium),
              Expanded(
                child: Text(
                  name == null ? l10n.mosquesNearYou : l10n.mosquesNear(name),
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          // The phone's place is read only when the person asks, with a
          // button that says so; opening the page never reads it (D-137).
          // What either gives is searched around, never saved (D-196).
          Wrap(
            spacing: AppTokens.spaceSmall,
            runSpacing: AppTokens.spaceSmall,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (locating)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const LocatingIndicator(),
                    const SizedBox(width: AppTokens.spaceSmall),
                    Flexible(child: Text(l10n.prayerLocating)),
                  ],
                )
              else
                FilledButton.tonalIcon(
                  onPressed: onLocate,
                  icon: const Icon(Icons.my_location),
                  label: Text(l10n.prayerMapCurrentLocation),
                ),
              OutlinedButton.icon(
                onPressed: onChooseMap,
                icon: const Icon(Icons.map_outlined),
                label: Text(l10n.prayerChooseMap),
              ),
            ],
          ),
          // Searching somewhere else: said plainly that the adhan stayed,
          // with the way to the page that does move it.
          if (elsewhere &&
              ref.watch(featuresProvider).has(AppFeature.prayerTimes)) ...[
            const SizedBox(height: AppTokens.spaceMedium),
            AppNotice(l10n.mosquesPlaceApart),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => context.go(AppRoute.prayerTimes.path),
                icon: const Icon(Icons.schedule),
                label: Text(l10n.mosquesPrayerPlace),
              ),
            ),
          ],
          const SizedBox(height: AppTokens.spaceMedium),
          _RadiusField(radius: radius),
          if (result != null &&
              result.complete &&
              result.mosques.isNotEmpty) ...[
            const SizedBox(height: AppTokens.spaceMedium),
            Wrap(
              spacing: AppTokens.spaceSmall,
              runSpacing: AppTokens.spaceSmall,
              children: [
                AppTag(
                  l10n.mosquesCount(
                    result.mosques.length,
                    ref.watch(displayDigitsFormatterProvider)(
                      '${result.mosques.length}',
                    ),
                  ),
                  icon: Icons.mosque_outlined,
                  tone: AppTagTone.primary,
                ),
                AppTag(
                  l10n.mosquesWithin(
                    mosqueDistance(context, ref, result.radius.toDouble()),
                  ),
                  icon: Icons.radar,
                  tone: AppTagTone.neutral,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// How far around the mosques are looked for: by itself, or a distance the
/// person chose, which is saved.
class _RadiusField extends ConsumerWidget {
  const _RadiusField({required this.radius});

  final int radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    String label(int metres) => metres == 0
        ? l10n.mosqueRadiusAuto
        : mosqueDistance(context, ref, metres.toDouble());
    return AppSelectField<int>(
      label: l10n.mosqueRadius,
      sheetTitle: l10n.mosqueRadius,
      value: radius,
      options: [
        for (final metres in NearbyMosques.choices)
          AppSelectOption(
            value: metres,
            label: label(metres),
            subtitle: metres == 0 ? l10n.mosqueRadiusAutoHint : null,
          ),
      ],
      onChanged: (metres) {
        final settings = ref.read(settingsProvider).value;
        if (settings == null) return;
        ref
            .read(settingsProvider.notifier)
            .save(settings.copyWith(mosqueRadius: metres));
      },
    );
  }
}

/// A note on the map about a mosque, still open: what it says, when it was
/// left, and how far; a tap opens it on OpenStreetMap.
class _NoteTile extends ConsumerWidget {
  const _NoteTile({required this.note, required this.nearby});

  final MapNote note;
  final NearbyMosques nearby;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final distance = mosqueDistance(
      context,
      ref,
      Geo.metresBetween(
        nearby.latitude,
        nearby.longitude,
        note.latitude,
        note.longitude,
      ),
    );
    final date = ref.watch(displayDigitsFormatterProvider)(
      DateFormat.yMMMd(Localizations.localeOf(context).languageCode)
          .format(note.created.toLocal()),
    );
    return AppTileCard(
      icon: Icons.sticky_note_2_outlined,
      title: note.headline,
      subtitle: l10n.mosqueNoteLine(distance, date),
      onTap: () => openLinkOrSay(context, ref, note.page),
    );
  }
}

/// One mosque: its name and address, a tag with how far it is, and where.
class _MosqueTile extends ConsumerWidget {
  const _MosqueTile({required this.mosque, required this.nearby});

  final Mosque mosque;
  final NearbyMosques nearby;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final distance = mosqueDistance(context, ref, nearby.metresTo(mosque));
    return AppTileCard(
      icon: Icons.mosque_outlined,
      title: mosqueName(context, mosque),
      subtitle: mosque.address,
      footer: MosqueSourceMarks(mosque: mosque),
      trailing: AppTag(
        distance,
        icon: Icons.near_me_outlined,
        tone: AppTagTone.primary,
      ),
      onTap: () => MosqueSheet.show(context, mosque: mosque, nearby: nearby),
    );
  }
}
