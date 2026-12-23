import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'app_prompt.dart';
import 'app_sheet.dart';
import 'app_star.dart';

/// Shared yes/no confirmation, shown as an [AppSheet] holding an [AppPrompt].
abstract final class AppConfirmSheet {
  /// Asks [title] with [message]. Returns true when the person picks
  /// [confirmLabel], false for [cancelLabel], and false when dismissed. A
  /// [destructive] confirmation is drawn as a caution. When [moot] completes
  /// the question no longer stands, and the sheet closes itself as dismissed.
  static Future<bool> show({
    required BuildContext context,
    required String title,
    required String message,
    required String confirmLabel,
    required String cancelLabel,
    IconData icon = Icons.help_outline_rounded,
    bool destructive = false,
    Future<void>? moot,
  }) async {
    final result = await AppSheet.show<bool>(
      context: context,
      builder: (context) => _Standing(
        moot: moot,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTokens.gutterCompact,
            AppTokens.spaceTiny,
            AppTokens.gutterCompact,
            AppTokens.sheetEndPadding,
          ),
          child: AppPrompt(
            icon: icon,
            tone: destructive ? AppTone.caution : AppTone.accent,
            title: title,
            message: message,
            primary: AppPromptAction(
              cancelLabel,
              () => Navigator.of(context).pop(false),
            ),
            tertiary: AppPromptAction(
              confirmLabel,
              () => Navigator.of(context).pop(true),
              destructive: destructive,
            ),
          ),
        ),
      ),
    );
    return result ?? false;
  }
}

/// Closes the sheet it is in once [moot] completes.
class _Standing extends StatefulWidget {
  const _Standing({required this.moot, required this.child});

  final Future<void>? moot;

  final Widget child;

  @override
  State<_Standing> createState() => _StandingState();
}

class _StandingState extends State<_Standing> {
  @override
  void initState() {
    super.initState();
    widget.moot?.then((_) {
      if (!mounted) return;
      // Not one already on its way out, nor one under another page.
      if (ModalRoute.of(context)?.isCurrent ?? false) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
