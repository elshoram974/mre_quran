import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../settings/application/digits_provider.dart';
import '../domain/mosque.dart';

/// The name of [mosque] in the app's language, or «a mosque» when the map
/// gives it none.
String mosqueName(BuildContext context, Mosque mosque) =>
    mosque.nameIn(Localizations.localeOf(context).languageCode) ??
    context.l10n.mosqueUnnamed;

/// How far a mosque is, in words: metres, rounded to ten, under a kilometre;
/// kilometres, to one decimal, under ten; whole kilometres beyond.
String mosqueDistance(BuildContext context, WidgetRef ref, double metres) {
  final l10n = context.l10n;
  final digits = ref.watch(displayDigitsFormatterProvider);
  if (metres < 1000) {
    final rounded = ((metres / 10).round() * 10).clamp(10, 990);
    return l10n.mosqueDistanceMetres(digits('$rounded'));
  }
  final km = metres / 1000;
  final text = km < 10 ? km.toStringAsFixed(1) : '${km.round()}';
  return l10n.mosqueDistanceKm(digits(text));
}
