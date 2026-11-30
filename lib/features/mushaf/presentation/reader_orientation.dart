import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/orientation_hold.dart';
import '../../../core/theme/app_platform.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../application/reader_orientation_provider.dart';

/// Whether the reader in [context] can be turned between portrait and
/// landscape by the app: on a phone it can; on a tablet the system turns it
/// only with the device, whatever the app asks ([canHoldOrientation]).
bool readerCanTurn(BuildContext context) => canHoldOrientation(context);

/// The orientations to ask the system for while the reader is held
/// [orientation]; on iOS when [cupertino].
///
/// Free is an empty list, which hands the choice back to the app's own (the
/// Info.plist on iOS, the manifest on Android). Upright on iOS asks for
/// portrait only: an iPhone app cannot be upside down (the Info.plist lists
/// no such orientation), and since iOS 16 the engine passes the whole list to
/// the window scene as it is.
List<DeviceOrientation> readerOrientations(
  ReaderOrientation orientation, {
  required bool cupertino,
}) => switch (orientation) {
  ReaderOrientation.free => const [],
  ReaderOrientation.landscape => const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ],
  ReaderOrientation.portrait when cupertino => const [
    DeviceOrientation.portraitUp,
  ],
  ReaderOrientation.portrait => const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ],
};

/// Holds the reader the way the person asked ([readerOrientationProvider])
/// while the reader is on screen, and gives the app back its own
/// orientations whenever it is not.
///
/// The reader is a tab that stays alive behind the others, so being on
/// screen is the [OrientationHoldScope]'s to tell, and the system is asked
/// through the app's one [OrientationHolds], which another page holding the
/// screen its own way (the Qibla compass) asks too. Where the system ignores
/// what the app asks ([readerCanTurn] is false) nothing is asked.
class ReaderOrientationScope extends ConsumerWidget {
  /// Creates the scope around the reader [child].
  const ReaderOrientationScope({super.key, required this.child});

  /// The reader.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orientation = ref.watch(readerOrientationProvider);
    return OrientationHoldScope(
      orientations: readerCanTurn(context)
          ? readerOrientations(orientation, cupertino: context.isCupertino)
          : const [],
      child: child,
    );
  }
}

/// How the reader is held, chosen among three: as the device turns
/// (automatic), upright, or sideways, with the gap above it; nothing where
/// the reader cannot be turned ([readerCanTurn]), as on a tablet.
///
/// Each is one tap away, whatever the screen is doing now: a phone already
/// held sideways is held so with one tap, and a reader held either way goes
/// back to turning with the device with one tap too.
class ReaderOrientationField extends ConsumerWidget {
  /// Creates the choice.
  const ReaderOrientationField({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!readerCanTurn(context)) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AppTokens.spaceMedium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.readerOrientation, style: theme.textTheme.titleSmall),
          const SizedBox(height: AppTokens.spaceSmall),
          AppSegmentedControl<ReaderOrientation>(
            value: ref.watch(readerOrientationProvider),
            onChanged: ref.read(readerOrientationProvider.notifier).hold,
            segments: {
              ReaderOrientation.free: l10n.readerOrientationAuto,
              ReaderOrientation.portrait: l10n.readerOrientationPortrait,
              ReaderOrientation.landscape: l10n.readerOrientationLandscape,
            },
          ),
          const SizedBox(height: AppTokens.spaceTiny),
          Text(
            l10n.readerOrientationDescription,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
