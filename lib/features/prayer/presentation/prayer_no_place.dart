import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/empty_state.dart';
import '../../permissions/domain/app_permission.dart';
import '../../permissions/presentation/permission_how_button.dart';
import '../data/location_source.dart';
import '../application/prayer_provider.dart';
import 'location_problem_notice.dart';

/// Asks to use the location once, for the pages that need a place.
class PrayerNoPlace extends ConsumerWidget {
  /// Creates the view. [denied] says the system refused the last request.
  const PrayerNoPlace({
    super.key,
    required this.denied,
    required this.onLocate,
    required this.onChooseMap,
    this.title,
    this.message,
  });

  /// What the view is for, where it is not the prayer times.
  final String? title;

  /// What choosing a place gives, under [title].
  final String? message;

  /// Whether the last request was refused.
  final bool denied;

  /// Called to ask for the location.
  final VoidCallback onLocate;

  /// Opens a map for choosing a location without device-location permission.
  final VoidCallback onChooseMap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final problem = ref.watch(locationProblemProvider);
    final reason = locationProblemMessage(l10n, problem);
    final action = locationProblemAction(l10n, problem);
    final locating = ref.watch(prayerLocatingProvider);
    // Scrolls where the page is short: large text, a phone on its side, or
    // the mini player under it.
    return Center(
      child: SingleChildScrollView(
        padding: pagePadding(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmptyState(
              icon: Icons.location_searching,
              title: title ?? l10n.prayerNoPlaceTitle,
              message: denied
                  ? (reason ?? l10n.adhkarLocationDenied)
                  : message ?? l10n.prayerNoPlaceBody,
              // While the place is read the button gives way to what is
              // happening: a fix can take a while, and a second tap would ask
              // again.
              actionLabel: locating ? null : l10n.prayerLocate,
              onAction: locating ? null : onLocate,
            ),
            if (locating)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const LocatingIndicator(),
                  const SizedBox(width: AppTokens.spaceSmall),
                  Flexible(child: Text(l10n.prayerLocating)),
                ],
              ),
            if (denied && action != null)
              OutlinedButton.icon(
                onPressed: () =>
                    ref.read(locationSourceProvider).openSettings(problem),
                icon: const Icon(Icons.settings_outlined),
                label: Text(action),
              ),
            if (denied && (action != null || problem == LocationProblem.denied))
              const PermissionHowButton(AppPermission.location),
            // A button with a border, not a bare word: it is the other way to
            // the same answer.
            const SizedBox(height: AppTokens.spaceSmall),
            OutlinedButton.icon(
              onPressed: onChooseMap,
              icon: const Icon(Icons.map_outlined),
              label: Text(l10n.prayerChooseMap),
            ),
          ],
        ),
      ),
    );
  }
}
