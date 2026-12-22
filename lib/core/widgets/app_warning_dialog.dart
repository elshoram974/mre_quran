import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_platform.dart';
import '../theme/app_tokens.dart';
import 'app_brand.dart';

/// A warning the person must answer before going on, as a dialog signed with
/// the app's name: the system's alert on iOS, a Material dialog on the theme's
/// paper elsewhere. For what is about to be lost by walking away; a plain yes
/// or no question uses `AppConfirmSheet`.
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
  }) async {
    void close(BuildContext context, bool acted) =>
        Navigator.of(context).pop(acted);
    Widget content() => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(message),
        if (emphasis != null) ...[
          const SizedBox(height: AppTokens.spaceSmall),
          Text(emphasis, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
        const SizedBox(height: AppTokens.spaceMedium),
        const Center(child: AppBrand()),
      ],
    );
    final result = context.isCupertino
        ? await showCupertinoDialog<bool>(
            context: context,
            builder: (context) => CupertinoAlertDialog(
              title: Text(title),
              content: content(),
              actions: [
                CupertinoDialogAction(
                  onPressed: () => close(context, false),
                  child: Text(dismissLabel),
                ),
                CupertinoDialogAction(
                  isDefaultAction: true,
                  onPressed: () => close(context, true),
                  child: Text(actionLabel),
                ),
              ],
            ),
          )
        : await showDialog<bool>(
            context: context,
            animationStyle: MediaQuery.disableAnimationsOf(context)
                ? AnimationStyle.noAnimation
                : null,
            builder: (context) => AlertDialog(
              scrollable: true,
              icon: const Icon(Icons.warning_amber_rounded),
              title: Text(title),
              content: content(),
              actions: [
                TextButton(
                  onPressed: () => close(context, false),
                  child: Text(dismissLabel),
                ),
                FilledButton(
                  onPressed: () => close(context, true),
                  child: Text(actionLabel),
                ),
              ],
            ),
          );
    return result ?? false;
  }
}
