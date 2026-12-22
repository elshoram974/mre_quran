import 'package:material_ui/material_ui.dart';

import 'app_dialog.dart';
import 'app_prompt.dart';
import 'app_star.dart';

/// A warning the person must answer before going on, as an [AppDialog] signed
/// with the app's name. For what is about to be lost by walking away; a plain
/// yes or no question uses `AppConfirmSheet`.
abstract final class AppWarningDialog {
  /// Says [title] and [message], then [emphasis] in bold. True when the person
  /// picks [actionLabel]; false for [dismissLabel], back, or (on Android) a
  /// tap outside.
  static Future<bool> show({
    required BuildContext context,
    required String title,
    required String message,
    required String actionLabel,
    required String dismissLabel,
    String? emphasis,
    IconData icon = Icons.warning_amber_rounded,
  }) async {
    final result = await AppDialog.show<bool>(
      context: context,
      builder: (context) => AppPrompt(
        icon: icon,
        tone: AppTone.caution,
        title: title,
        message: message,
        emphasis: emphasis,
        primary: AppPromptAction(
          actionLabel,
          () => Navigator.of(context).pop(true),
        ),
        tertiary: AppPromptAction(
          dismissLabel,
          () => Navigator.of(context).pop(false),
        ),
      ),
    );
    return result ?? false;
  }
}
