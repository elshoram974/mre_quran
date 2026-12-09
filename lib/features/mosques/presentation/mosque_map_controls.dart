import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_pin_map.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../prayer/application/prayer_provider.dart';
import '../../prayer/presentation/location_problem_notice.dart';

/// How close the map is when the pin is put on one building.
const double mosqueMapZoom = 18;

/// Reads the phone's place for a map, only because the person tapped for it
/// (the permission is asked here and never at launch), and says in a snack
/// bar why when it cannot be had. Returns null then.
///
/// It reads the place through the prayer feature's location source, which
/// does not need Google Play services; it does not save the place.
Future<MapPoint?> readPlaceForMap(BuildContext context, WidgetRef ref) async {
  final place = await ref.read(prayerProvider.notifier).previewDeviceLocation();
  if (place != null) {
    return (latitude: place.latitude, longitude: place.longitude);
  }
  if (!context.mounted) return null;
  final l10n = context.l10n;
  final problem = ref.read(locationProblemProvider);
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    AppSnackBar(
      locationProblemMessage(l10n, problem) ?? l10n.mosqueLocationFailed,
    ),
  );
  return null;
}

/// A round button over a map.
class MosqueMapButton extends StatelessWidget {
  /// Creates the button; [onPressed] is null while it cannot be used.
  const MosqueMapButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  /// Its glyph.
  final IconData icon;

  /// What it does, in words, which a screen reader says too.
  final String tooltip;

  /// What a tap does.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    onPressed: onPressed,
    tooltip: tooltip,
    icon: Icon(icon),
  );
}

/// What to do with the map, in a small card over it.
class MosqueMapHint extends StatelessWidget {
  /// Creates the hint.
  const MosqueMapHint(this.text, {super.key});

  /// The words.
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: AppTokens.mapCreditOpacity),
        borderRadius: BorderRadius.circular(AppTokens.radiusField),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppTokens.spaceMedium,
          vertical: AppTokens.spaceSmall,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.pan_tool_alt_outlined,
              size: AppTokens.iconSmall,
              color: scheme.primary,
            ),
            const SizedBox(width: AppTokens.spaceSmall),
            Flexible(
              child: Text(
                text,
                style: Theme.of(context).textTheme.labelLarge,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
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
