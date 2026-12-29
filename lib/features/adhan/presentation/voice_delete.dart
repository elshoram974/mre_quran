import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_confirm_sheet.dart';

/// Asks before a sound kept for the alert is removed from the phone, and
/// removes it with [delete] once the person says yes.
Future<void> confirmVoiceDelete(
  BuildContext context,
  Future<void> Function() delete,
) async {
  final l10n = context.l10n;
  final sure = await AppConfirmSheet.show(
    context: context,
    title: l10n.adhanDeleteTitle,
    message: l10n.adhanDeleteMessage,
    confirmLabel: l10n.adhanDelete,
    cancelLabel: l10n.adhanCancel,
    icon: Icons.delete_outline_rounded,
    destructive: true,
  );
  if (sure) await delete();
}
