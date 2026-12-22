import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../domain/app_permission.dart';
import 'permission_guide_sheet.dart';

/// «I don't know how to turn it on»: opens the guide of [permission]. Beside
/// every button that asks the phone for something.
class PermissionHowButton extends StatelessWidget {
  /// Creates the button for [permission].
  const PermissionHowButton(this.permission, {super.key});

  /// What the guide is about.
  final AppPermission permission;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () =>
        unawaited(showPermissionGuide(context, permission: permission)),
    icon: const Icon(Icons.help_outline_rounded),
    label: Text(context.l10n.permHowTo),
  );
}
