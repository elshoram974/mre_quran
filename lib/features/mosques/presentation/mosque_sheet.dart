import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../app/router.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/links/link_opener.dart';
import '../../../core/links/map_links.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_late.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../../core/widgets/app_tag.dart';
import '../application/mosque_providers.dart';
import '../../settings/application/digits_provider.dart';
import '../domain/mosque.dart';
import 'mosque_attribution.dart';
import 'mosque_labels.dart';

/// Where a mosque is: its name, how far, its address, and the way to it in
/// Google Maps, on foot or by car, or the place itself on the map. One whose
/// place is Google's is credited, and opens on Google's map only.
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
    expandable: true,
    initialSize: 0.75,
    builder: (context) => MosqueSheet(mosque: mosque, nearby: nearby),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final address = mosque.address;
    final name = mosqueName(context, mosque);
    final distance = mosqueDistance(context, ref, nearby.metresTo(mosque));
    // What a report is about: nothing for a mosque only Google has.
    final mapEntry = mosque.mapEntry;
    void open(Uri uri) => openLinkOrSay(context, ref, uri);
    Uri way({required bool driving}) => AppConfig.directions(
      mosque.latitude,
      mosque.longitude,
      driving: driving,
      placeId: mosque.placeId,
    );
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
          if (mosque.mayHavePhoto) ...[_Photos(mosque: mosque)],
          AppSheetTitle(name, icon: Icons.mosque_outlined),
          const SizedBox(height: AppTokens.spaceSmall),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppTag(
              l10n.mosqueAway(distance),
              icon: Icons.near_me_outlined,
              tone: AppTagTone.primary,
            ),
          ),
          if (address != null) ...[
            const SizedBox(height: AppTokens.spaceSmall),
            Text(
              address,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: AppTokens.spaceSmall),
          MosqueAttribution(
            mosques: [mosque],
            openStreetMap: mosque.onOpenStreetMap,
          ),
          const SizedBox(height: AppTokens.spaceLarge),
          Wrap(
            spacing: AppTokens.spaceSmall,
            runSpacing: AppTokens.spaceSmall,
            children: [
              FilledButton.icon(
                onPressed: () => open(way(driving: false)),
                icon: const Icon(Icons.directions_walk),
                label: Text(l10n.mosqueWalk),
              ),
              FilledButton.tonalIcon(
                onPressed: () => open(way(driving: true)),
                icon: const Icon(Icons.directions_car_outlined),
                label: Text(l10n.mosqueDrive),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          OutlinedButton.icon(
            onPressed: () => openPlaceInMaps(
              context,
              ref,
              latitude: mosque.latitude,
              longitude: mosque.longitude,
              label: name,
              googlePlaceId: mosque.placeId,
            ),
            icon: const Icon(Icons.map_outlined),
            label: Text(
              mosque.fromGoogle ? l10n.mosqueOnGoogleMaps : l10n.mosqueOnMap,
            ),
          ),
          if (mapEntry != null) ...[
            const SizedBox(height: AppTokens.spaceLarge),
            AppSectionHeader(
              title: l10n.mosqueAbout,
              subtitle: AppConfig.openStreetMapName,
            ),
            _Details(mosque: mosque, open: open),
            const SizedBox(height: AppTokens.spaceSmall),
            if (ref.watch(featuresProvider).has(AppFeature.mosqueReports))
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.push(AppRoute.mosqueAdd.path, extra: mapEntry);
                  },
                  icon: const Icon(Icons.edit_note_outlined),
                  label: Text(l10n.mosqueDetailsAdd),
                ),
              ),
          ],
          // Last, so an answer that comes late moves nothing.
          if (mosque.fromGoogle) _GoogleDetails(mosque: mosque),
        ],
      ),
    );
  }
}

/// The photos of a mosque, side by side; a tap shows one whole. While its
/// Wikidata item is asked, a grey box keeps the photos' place.
class _Photos extends ConsumerWidget {
  const _Photos({required this.mosque});

  final Mosque mosque;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photos = ref.watch(mosquePhotosProvider(mosque));
    final shown = photos.value ?? mosque.photos;
    if (photos.hasValue && shown.isEmpty) return const SizedBox.shrink();
    // The room under the photos goes when they do.
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppTokens.spaceMedium),
      child: SizedBox(
        height: AppTokens.photoStripHeight,
        child: shown.isEmpty
            ? const _PhotoBox(child: null)
            : ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: shown.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppTokens.spaceSmall),
                itemBuilder: (context, index) {
                  final photo = shown[index];
                  return AspectRatio(
                    aspectRatio: shown.length == 1 ? 16 / 9 : 4 / 3,
                    child: Semantics(
                      button: true,
                      image: true,
                      label: context.l10n.mosquePhoto(
                        mosqueName(context, mosque),
                      ),
                      child: _PhotoBox(
                        onTap: () => _PhotoViewer.show(context, photo),
                        child: _NetworkPhoto(photo.image),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

/// A rounded box a photo sits in, grey until it comes.
class _PhotoBox extends StatelessWidget {
  const _PhotoBox({required this.child, this.onTap});

  final Widget? child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppTokens.radiusCard),
    child: Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.expand(child: child),
      ),
    ),
  );
}

/// A photo from the web: grey while it comes, a glyph if it cannot.
class _NetworkPhoto extends StatelessWidget {
  const _NetworkPhoto(this.uri, {this.fit = BoxFit.cover});

  final Uri uri;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => Image.network(
    uri.toString(),
    fit: fit,
    excludeFromSemantics: true,
    loadingBuilder: (context, child, progress) =>
        progress == null ? child : const SizedBox.shrink(),
    errorBuilder: (context, _, _) => Center(
      child: Icon(
        Icons.broken_image_outlined,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// One photo, whole, to look at closely, with where it is kept; its page
/// says who took it and under what licence.
class _PhotoViewer extends ConsumerWidget {
  const _PhotoViewer(this.photo);

  final MosquePhoto photo;

  static Future<void> show(BuildContext context, MosquePhoto photo) =>
      AppSheet.show<void>(
        context: context,
        expandable: true,
        initialSize: 0.9,
        builder: (context) => _PhotoViewer(photo),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        0,
        AppTokens.gutterCompact,
        MediaQuery.paddingOf(context).bottom + AppTokens.gutterWide,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTokens.radiusCard),
            child: InteractiveViewer(
              maxScale: 5,
              child: _NetworkPhoto(photo.image, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => openLinkOrSay(context, ref, photo.page),
              icon: const Icon(Icons.copyright_outlined),
              label: Text(switch (photo.source) {
                PhotoSource.wikimediaCommons => l10n.mosquePhotoCommons,
                PhotoSource.panoramax => l10n.mosquePhotoPanoramax,
              }),
            ),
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
          _Facilities(facilities: mosque.facilities),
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

/// What Google Maps says the mosque has, apart from what OpenStreetMap says
/// and under its own name. Toilets and parking are asked when the sheet
/// opens; with nothing to say, the whole block is left out.
class _GoogleDetails extends ConsumerWidget {
  const _GoogleDetails({required this.mosque});

  final Mosque mosque;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asked = ref.watch(mosqueGoogleDetailsProvider(mosque.placeId!));
    final details = asked.value;
    final facilities = {...mosque.googleFacilities, ...?details?.facilities};
    if (facilities.isEmpty) {
      if (!asked.isLoading) return const SizedBox.shrink();
      return const AppLate(
        child: Padding(
          padding: EdgeInsetsDirectional.only(top: AppTokens.spaceLarge),
          child: Center(child: CircularProgressIndicator.adaptive()),
        ),
      );
    }
    final others = {...mosque.attributions, ...?details?.attributions};
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AppTokens.spaceLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // With no block of OpenStreetMap's above, this one is «about».
          if (!mosque.onOpenStreetMap)
            AppSectionHeader(title: context.l10n.mosqueAbout),
          MosqueAttribution(
            mosques: [
              Mosque(
                id: mosque.id,
                placeId: mosque.placeId,
                latitude: mosque.latitude,
                longitude: mosque.longitude,
                attributions: others.toList(),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          _Facilities(facilities: facilities),
        ],
      ),
    );
  }
}

/// Facilities as chips: each there, or said to be missing.
class _Facilities extends StatelessWidget {
  const _Facilities({required this.facilities});

  final Map<MosqueFacility, bool> facilities;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: AppTokens.spaceSmall,
      runSpacing: AppTokens.spaceSmall,
      children: [
        for (final MapEntry(key: facility, value: has) in facilities.entries)
          Chip(
            avatar: Icon(
              has ? Icons.check_circle_outline : Icons.cancel_outlined,
              size: AppTokens.iconSmall,
              color: has ? scheme.primary : scheme.error,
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
