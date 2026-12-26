import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_map_preview.dart';
import '../../../core/widgets/app_pin_map.dart';
import '../../settings/application/digits_provider.dart';
import '../application/place_providers.dart';
import '../domain/prayer_times.dart';

/// The place a page works from, said plainly: where it came from, when it was
/// found, and a small map of it, which shows where that is better than a name
/// would. A tap on the map, or the button on it, opens it large to choose
/// another; a button reads the phone. The Qibla, the prayer times and the
/// mosques show the same card (D-234).
class PlaceCard extends ConsumerWidget {
  /// Creates the card.
  const PlaceCard({
    super.key,
    required this.owner,
    required this.shown,
    required this.locating,
    required this.onLocate,
    required this.onOpenMap,
    this.locateLabel,
    this.footer = const [],
    this.route,
    this.underPin,
    this.zoom = 14,
  });

  /// Whose page it is on.
  final PlaceOwner owner;

  /// The place; null while it loads, and the card keeps its shape.
  final ShownPlace? shown;

  /// Whether the phone is being asked where it is.
  final bool locating;

  /// Takes the phone's place, from the person's tap.
  final VoidCallback onLocate;

  /// Opens the map at the place, to see it or choose another.
  final VoidCallback onOpenMap;

  /// What the button that reads the phone says, where not the usual words.
  final String? locateLabel;

  /// What the page adds under the buttons.
  final List<Widget> footer;

  /// How close the small map stands.
  final double zoom;

  /// Lines the small map draws from the place.
  final List<List<MapPoint>> Function(MapPoint from)? route;

  /// What the small map draws at the place, beneath its pin.
  final Widget? underPin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final language = Localizations.localeOf(context).languageCode;
    final shown = this.shown;
    final place = shown?.place;
    final String status;
    // Said in words too: a spinner alone does not say what is waited for.
    if (locating) {
      status = l10n.prayerLocating;
    } else if (shown == null) {
      status = '';
    } else if (shown.from != owner) {
      status = switch (shown.from) {
        PlaceOwner.adhan => l10n.placeFromAdhan,
        PlaceOwner.qibla => l10n.placeFromQibla,
        PlaceOwner.mosques => l10n.placeFromMosques,
      };
    } else if (shown.now) {
      status = l10n.placeNow;
    } else if (shown.place.picked) {
      status = l10n.placePicked;
    } else {
      status = l10n.placeSaved;
    }
    final accuracy = place?.accuracy;
    final takenAt = place?.takenAt;
    final detail = (shown?.now ?? false) && accuracy != null
        ? l10n.placeAccuracy(digits('${accuracy < 1 ? 1 : accuracy.round()}'))
        : takenAt == null
        ? ''
        : l10n.placeTakenAt(
            digits(DateFormat.yMMMd(language).format(takenAt)),
            digits(DateFormat.jm(language).format(takenAt)),
          );
    return AppCard(
      padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            container: true,
            child: Row(
              children: [
                const AppIconBadge(Icons.location_on, emphasized: true),
                const SizedBox(width: AppTokens.spaceMedium),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(status, style: theme.textTheme.titleMedium),
                      // Kept when empty, so nothing moves as it fills.
                      Text(
                        detail,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          AppMapPreview(
            point: place == null
                ? null
                : (latitude: place.latitude, longitude: place.longitude),
            openTooltip: l10n.placeOpenMap,
            onOpen: onOpenMap,
            route: route,
            underPin: underPin,
            zoom: zoom,
            actions: [
              AppMapAction.myLocation(
                tooltip: locateLabel ?? l10n.prayerMapCurrentLocation,
                busy: locating,
                onPressed: onLocate,
              ),
            ],
          ),
          ...footer,
        ],
      ),
    );
  }
}
