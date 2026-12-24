import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_pin_map.dart';
import '../../../core/widgets/place_name_credit.dart';
import '../../settings/application/digits_provider.dart';
import '../application/place_providers.dart';
import '../domain/prayer_times.dart';
import 'location_problem_notice.dart';
import 'prayer_labels.dart';

/// The place a page works from, said plainly: where it came from, its name,
/// when it was found, a small map of it, and the two ways to change it. The
/// Qibla, the prayer times and the mosques show the same card (D-234).
class PlaceCard extends ConsumerWidget {
  /// Creates the card.
  const PlaceCard({
    super.key,
    required this.owner,
    required this.shown,
    required this.locating,
    required this.onLocate,
    required this.onOpenMap,
    this.heading,
    this.locateLabel,
    this.footer = const [],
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

  /// Said instead of the place's name, where the page words it itself.
  final String? heading;

  /// What the button that reads the phone says, where not the usual words.
  final String? locateLabel;

  /// What the page adds under the buttons.
  final List<Widget> footer;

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
    if (shown == null) {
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
    final title =
        heading ??
        place?.name ??
        (place == null
            ? ''
            : l10n.prayerPlaceLine(
                formatPrayerCoordinate(place.latitude, digits),
                formatPrayerCoordinate(place.longitude, digits),
              ));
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
                      Text(
                        status,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      Text(title, style: theme.textTheme.titleMedium),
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
          Semantics(
            button: true,
            label: l10n.placeOpenMap,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: place == null ? null : onOpenMap,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTokens.radiusField),
                child: SizedBox(
                  height: AppTokens.mapPreviewHeight,
                  child: ColoredBox(
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: place == null
                        ? null
                        : ExcludeSemantics(
                            child: IgnorePointer(
                              child: AppPinMap.preview(
                                key: ValueKey((
                                  place.latitude,
                                  place.longitude,
                                )),
                                initial: (
                                  latitude: place.latitude,
                                  longitude: place.longitude,
                                ),
                                zoom: 14,
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          Wrap(
            spacing: AppTokens.spaceSmall,
            runSpacing: AppTokens.spaceSmall,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // While the phone is asked it says so and takes no tap.
              FilledButton.tonalIcon(
                onPressed: locating ? null : onLocate,
                icon: locating
                    ? const LocatingIndicator()
                    : const Icon(Icons.my_location),
                label: Text(
                  locating
                      ? l10n.prayerLocating
                      : locateLabel ?? l10n.prayerMapCurrentLocation,
                ),
              ),
              OutlinedButton.icon(
                onPressed: onOpenMap,
                icon: const Icon(Icons.map_outlined),
                label: Text(l10n.prayerChooseMap),
              ),
            ],
          ),
          // Who gave the name (D-184, D-225).
          if (place?.name != null) ...[
            const SizedBox(height: AppTokens.spaceSmall),
            PlaceNameCredit(source: place?.nameSource),
          ],
          ...footer,
        ],
      ),
    );
  }
}
