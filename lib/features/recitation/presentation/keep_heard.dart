import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_platform.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_bar_action.dart';
import '../../../core/widgets/app_warning_dialog.dart';
import '../application/recitation_providers.dart';

/// Whether what is listened to is saved as it plays. On until the person says
/// otherwise (D-265).
bool watchKeepHeard(WidgetRef ref) => ref.watch(
  recitationPrefsProvider.select((prefs) => prefs.value?.keepHeard ?? true),
);

/// Saves what is listened to from now on, or stops; stopping asks first. The
/// one way every switch of it goes through.
Future<void> setKeepHeard(
  BuildContext context,
  WidgetRef ref, {
  required bool on,
}) async {
  // Read first: the player may close under the question.
  final prefs = ref.read(recitationPrefsProvider.notifier);
  if (!on) {
    final l10n = context.l10n;
    final sure = await AppWarningDialog.show(
      context: context,
      title: l10n.recKeepOffTitle,
      message: l10n.recKeepOffMessage,
      emphasis: l10n.recKeepOffStays,
      actionLabel: l10n.recKeepOffConfirm,
      dismissLabel: l10n.recStorageCancel,
    );
    if (!sure) return;
  }
  await prefs.change((value) => value.copyWith(keepHeard: on));
}

/// The switch in the player: a chip, checked while what is heard is saved
/// (D-297).
class KeepHeardChip extends ConsumerWidget {
  /// Creates the chip.
  const KeepHeardChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keep = watchKeepHeard(ref);
    return FilterChip(
      key: const ValueKey('keep-heard'),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      avatar: keep
          ? null
          : const Icon(Icons.save_alt_rounded, size: AppTokens.iconSmall),
      label: Text(context.l10n.recKeepShort),
      selected: keep,
      onSelected: (on) => setKeepHeard(context, ref, on: on),
    );
  }
}

/// The switch in the Listen page's bar, in reach wherever the page is
/// scrolled: filled and checked while what is heard is saved (D-297).
class KeepHeardAction extends ConsumerWidget {
  /// Creates the action.
  const KeepHeardAction({super.key});

  static const double _wordsFit = 360;

  /// iOS centres the page's name in the bar, so words need much more there.
  static const double _wordsFitCentred = 600;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keep = watchKeepHeard(ref);
    // The bar holds the page's name and the storage beside this: without room
    // for all three in words, the icon alone.
    final scale = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: AppTokens.chromeTextScaleMax)
        .scale(1);
    return AppBarAction(
      compact:
          MediaQuery.sizeOf(context).width / scale <
          (context.isCupertino ? _wordsFitCentred : _wordsFit),
      key: const ValueKey('keep-heard'),
      icon: keep ? Icons.check_rounded : Icons.save_alt_rounded,
      label: context.l10n.recKeepShort,
      selected: keep,
      onPressed: () => setKeepHeard(context, ref, on: !keep),
    );
  }
}
