import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../../core/widgets/app_switch_tile.dart';
import '../../../core/widgets/app_warning_dialog.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../settings/application/digits_provider.dart';
import '../application/recitation_providers.dart';
import '../application/recitation_storage_providers.dart';
import '../domain/recitation_prefs.dart';
import 'recitation_storage_format.dart';

const int _mb = 1024 * 1024;
const int _gb = 1024 * _mb;

/// The caps offered, in bytes; 0 is no cap.
const List<int> recitationStorageCaps = [
  100 * _mb,
  500 * _mb,
  _gb,
  2 * _gb,
  5 * _gb,
  0,
];

/// Tells how much space was freed, or that nothing was.
void showStorageFreed(
  BuildContext context,
  WidgetRef ref,
  int freed, {
  bool clean = false,
}) {
  final l10n = context.l10n;
  final digits = ref.read(displayDigitsFormatterProvider);
  final text = freed > 0
      ? l10n.recStorageDeleted(formatStorageSize(l10n, freed, digits))
      : (clean ? l10n.recStorageCleanNothing : null);
  if (text == null) return;
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(AppSnackBar(text));
}

/// «الحد الأقصى للمساحة»: the most recitation may keep on the phone.
class RecitationStorageLimit extends ConsumerWidget {
  /// Creates the control.
  const RecitationStorageLimit({super.key});

  /// Sets the cap, asking first when less than what is kept: the oldest of it
  /// is then deleted.
  Future<void> _setCap(BuildContext context, WidgetRef ref, int cap) async {
    final l10n = context.l10n;
    final digits = ref.read(displayDigitsFormatterProvider);
    final prefs = ref.read(recitationPrefsProvider.notifier);
    if (cap > 0) {
      final kept = await ref.read(listenedBytesProvider.future);
      if (kept > cap) {
        if (!context.mounted) return;
        final sure = await AppConfirmSheet.show(
          context: context,
          title: l10n.recStorageLimitAsk,
          message: l10n.recStorageLimitAskMessage(
            formatStorageSize(l10n, kept, digits),
          ),
          confirmLabel: l10n.recStorageDeleteConfirm,
          cancelLabel: l10n.recStorageCancel,
          icon: Icons.delete_outline_rounded,
          destructive: true,
        );
        if (!sure) return;
      }
    }
    await prefs.change((p) => p.copyWith(storageCapBytes: cap));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final cap = ref.watch(
      recitationPrefsProvider.select(
        (prefs) =>
            prefs.value?.storageCapBytes ??
            RecitationPrefs.defaultStorageCapBytes,
      ),
    );
    String label(int bytes) => bytes == 0
        ? l10n.recStorageCapNone
        : formatStorageSize(l10n, bytes, digits);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSelectField<int>(
          key: const ValueKey('recStorageCap'),
          label: l10n.recStorageLimitTitle,
          sheetTitle: l10n.recStorageLimitTitle,
          value: cap,
          options: [
            for (final bytes in recitationStorageCaps)
              AppSelectOption<int>(value: bytes, label: label(bytes)),
          ],
          onChanged: (bytes) => unawaited(_setCap(context, ref, bytes)),
        ),
        const SizedBox(height: AppTokens.spaceSmall),
        Text(
          l10n.recStorageLimitHint,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Whether what is listened to is kept. On until the person says otherwise,
/// and turning it off asks first.
class RecitationStorageKeep extends ConsumerWidget {
  /// Creates the switch.
  const RecitationStorageKeep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final keep = ref.watch(
      recitationPrefsProvider.select((prefs) => prefs.value?.keepHeard ?? true),
    );
    return AppSwitchTile(
      key: const ValueKey('recStorageKeep'),
      value: keep,
      icon: Icons.save_alt_rounded,
      title: l10n.recKeepTitle,
      subtitle: keep ? l10n.recKeepOn : l10n.recKeepOff,
      onChanged: (on) async {
        if (!on) {
          final sure = await AppWarningDialog.show(
            context: context,
            title: l10n.recKeepOffTitle,
            message: l10n.recKeepOffMessage,
            emphasis: l10n.recKeepOffStays,
            actionLabel: l10n.recKeepOffConfirm,
            dismissLabel: l10n.recStorageCancel,
          );
          if (!sure || !context.mounted) return;
        }
        await ref
            .read(recitationPrefsProvider.notifier)
            .change((prefs) => prefs.copyWith(keepHeard: on));
      },
    );
  }
}

/// «ما استمعت إليه»: what the player kept on its own of what was heard
/// (D-256), and the delete of it.
class RecitationStorageHeard extends ConsumerWidget {
  /// Creates the row for [bytes] kept.
  const RecitationStorageHeard({super.key, required this.bytes});

  /// What it takes on the phone.
  final int bytes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    return AppTileCard(
      key: const ValueKey('recStorageHeard'),
      icon: Icons.history_rounded,
      title: l10n.recHeardTitle,
      subtitle:
          ref.watch(
            recitationPrefsProvider.select(
              (prefs) => prefs.value?.keepHeard ?? true,
            ),
          )
          ? l10n.recHeardHint(formatStorageSize(l10n, bytes, digits))
          : l10n.recHeardHintOff(formatStorageSize(l10n, bytes, digits)),
      // Only the button deletes: a press on the row does nothing.
      trailing: IconButton(
        tooltip: l10n.recHeardClearTitle,
        icon: const Icon(Icons.delete_outline),
        onPressed: () async {
          final confirmed = await AppConfirmSheet.show(
            context: context,
            title: l10n.recHeardClearTitle,
            message: l10n.recHeardClearMessage,
            confirmLabel: l10n.recStorageDeleteConfirm,
            cancelLabel: l10n.recStorageCancel,
            icon: Icons.delete_outline,
            destructive: true,
          );
          if (!confirmed) return;
          await ref.read(recitationStorageActionsProvider).forgetAllListened();
          if (context.mounted) showStorageFreed(context, ref, bytes);
        },
      ),
    );
  }
}

/// «تنظيف القديم»: removes what was not played for 30 days.
class RecitationStorageClean extends ConsumerWidget {
  /// Creates the row.
  const RecitationStorageClean({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    return AppTileCard(
      key: const ValueKey('recStorageClean'),
      icon: Icons.cleaning_services_outlined,
      title: l10n.recStorageCleanTitle,
      subtitle: l10n.recStorageCleanHint(
        digits('${RecitationStorageActions.oldAge.inDays}'),
      ),
      onTap: () async {
        final sure = await AppConfirmSheet.show(
          context: context,
          title: l10n.recStorageCleanAsk,
          message: l10n.recStorageCleanHint(
            digits('${RecitationStorageActions.oldAge.inDays}'),
          ),
          confirmLabel: l10n.recStorageDeleteConfirm,
          cancelLabel: l10n.recStorageCancel,
          icon: Icons.cleaning_services_outlined,
          destructive: true,
        );
        if (!sure) return;
        final freed = await ref
            .read(recitationStorageActionsProvider)
            .cleanOld();
        if (context.mounted) {
          showStorageFreed(context, ref, freed, clean: true);
        }
      },
    );
  }
}

/// «حذف كل التلاوات المحفوظة», apart from everything else on the page.
class RecitationStorageDeleteAll extends ConsumerWidget {
  /// Creates the button; [bytes] is what would be deleted.
  const RecitationStorageDeleteAll({super.key, required this.bytes});

  /// What would be deleted: the downloads and what was listened to.
  final int bytes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      key: const ValueKey('recStorageDeleteAll'),
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.error,
        side: BorderSide(color: scheme.error),
        minimumSize: const Size.fromHeight(AppTokens.minTarget),
      ),
      icon: const Icon(Icons.delete_outline),
      label: Text(l10n.recStorageDeleteAll),
      onPressed: () async {
        final digits = ref.read(displayDigitsFormatterProvider);
        final confirmed = await AppConfirmSheet.show(
          context: context,
          title: l10n.recStorageDeleteAllTitle,
          message: l10n.recStorageDeleteAllMessage(
            formatStorageSize(l10n, bytes, digits),
          ),
          confirmLabel: l10n.recStorageDeleteConfirm,
          cancelLabel: l10n.recStorageCancel,
          icon: Icons.delete_sweep_outlined,
          destructive: true,
        );
        if (!confirmed) return;
        try {
          await ref.read(recitationStorageActionsProvider).deleteAll();
          if (context.mounted) {
            showStorageFreed(context, ref, bytes);
          }
        } on Object {
          if (context.mounted) {
            ScaffoldMessenger.maybeOf(context)
                ?.showSnackBar(AppSnackBar(l10n.recStorageDeleteFailed));
          }
        }
      },
    );
  }
}
