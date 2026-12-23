import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/digits_provider.dart';
import '../domain/mosque.dart';

/// The name of [mosque] in the app's language, or «a mosque» when the map
/// gives it none.
String mosqueName(BuildContext context, Mosque mosque) =>
    mosque.nameIn(Localizations.localeOf(context).languageCode) ??
    context.l10n.mosqueUnnamed;

/// How far a mosque is, in words: metres, rounded to ten, under a kilometre;
/// kilometres, to one decimal, under ten (none when it is whole); whole
/// kilometres beyond.
String mosqueDistance(BuildContext context, WidgetRef ref, double metres) {
  final l10n = context.l10n;
  final digits = ref.watch(displayDigitsFormatterProvider);
  if (metres < 1000) {
    final rounded = ((metres / 10).round() * 10).clamp(10, 990);
    return l10n.mosqueDistanceMetres(digits('$rounded'));
  }
  final km = metres / 1000;
  final tenths = (km * 10).round();
  final text = km >= 10 || tenths % 10 == 0
      ? '${km.round()}'
      : km.toStringAsFixed(1);
  return l10n.mosqueDistanceKm(digits(text));
}

/// The name of [facility].
String mosqueFacilityName(AppLocalizations l10n, MosqueFacility facility) =>
    switch (facility) {
      MosqueFacility.wudu => l10n.mosqueFacilityWudu,
      MosqueFacility.toilets => l10n.mosqueFacilityToilets,
      MosqueFacility.drinkingWater => l10n.mosqueFacilityDrinkingWater,
      MosqueFacility.womenArea => l10n.mosqueFacilityWomen,
      MosqueFacility.wheelchair => l10n.mosqueFacilityWheelchair,
      MosqueFacility.parking => l10n.mosqueFacilityParking,
      MosqueFacility.friday => l10n.mosqueFacilityFriday,
    };

/// The glyph of [facility].
IconData mosqueFacilityIcon(MosqueFacility facility) => switch (facility) {
  MosqueFacility.wudu => Icons.water_drop_outlined,
  MosqueFacility.toilets => Icons.wc_outlined,
  MosqueFacility.drinkingWater => Icons.local_drink_outlined,
  MosqueFacility.womenArea => Icons.woman_outlined,
  MosqueFacility.wheelchair => Icons.accessible_outlined,
  MosqueFacility.parking => Icons.local_parking_outlined,
  MosqueFacility.friday => Icons.event_available_outlined,
};
