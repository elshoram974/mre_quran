import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_pin_map.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../prayer/application/prayer_provider.dart';
import '../../prayer/data/location_source.dart';
import '../../prayer/presentation/location_problem_notice.dart';
import '../../permissions/presentation/permission_warning.dart';

/// How close the map is when the pin is put on one building.
const double mosqueMapZoom = 18;

/// Reads the phone's place for a map, only because the person tapped for it
/// (the permission is asked here and never at launch). Returns null when it
/// cannot be had, and says why: a permission or the location service in a
/// dialog with the way to put it right ([retry] reads again), anything else
/// in a snack bar.
///
/// It reads the place through the prayer feature's location source, which
/// does not need Google Play services; it does not save the place.
Future<MapPoint?> readPlaceForMap(
  BuildContext context,
  WidgetRef ref, {
  required Future<void> Function() retry,
}) async {
  final place = await ref.read(prayerProvider.notifier).previewDeviceLocation();
  if (place != null) {
    return (latitude: place.latitude, longitude: place.longitude);
  }
  if (!context.mounted) return null;
  final l10n = context.l10n;
  final problem = ref.read(locationProblemProvider);
  if (problem != LocationProblem.none && problem != LocationProblem.noFix) {
    // Not waited for: the button stops spinning under the dialog.
    unawaited(warnLocation(context, ref, retry: retry));
    return null;
  }
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    AppSnackBar(
      locationProblemMessage(l10n, problem) ?? l10n.mosqueLocationFailed,
    ),
  );
  return null;
}

/// The strip under a map form that keeps its button in sight.
class MosqueBottomBar extends StatelessWidget {
  /// Creates the bar around [child].
  const MosqueBottomBar({super.key, required this.child});

  /// The button.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: BorderDirectional(
          top: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppTokens.gutterCompact,
            vertical: AppTokens.spaceMedium,
          ),
          child: child,
        ),
      ),
    );
  }
}
