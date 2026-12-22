import 'package:cupertino_ui/cupertino_ui.dart' show showCupertinoDialog;
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_glass.dart';
import '../theme/app_platform.dart';
import '../theme/app_tokens.dart';
import 'app_star.dart';

/// Shared dialog: the app's paper, corners and crown, scrolling when its words
/// are longer than the screen (large text). On iOS it is a panel of liquid
/// glass that a tap outside does not close, as the system's alerts do; on
/// Android a Material dialog that a tap outside closes.
abstract final class AppDialog {
  /// Shows a dialog holding what [builder] builds, usually an `AppPrompt`, and
  /// returns the value it is popped with.
  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
  }) {
    if (context.isCupertino) {
      return showCupertinoDialog<T>(
        context: context,
        builder: (context) => _Glass(child: builder(context)),
      );
    }
    return showDialog<T>(
      context: context,
      animationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.all(AppTokens.dialogInset),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppTokens.dialogMaxWidth),
          child: AppDialogPanel(child: builder(context)),
        ),
      ),
    );
  }
}

/// The inside of an [AppDialog]: the crown, the padding and the scrolling.
class AppDialogPanel extends StatelessWidget {
  /// Creates the panel around [child].
  const AppDialogPanel({super.key, required this.child});

  /// The dialog's content.
  final Widget child;

  @override
  Widget build(BuildContext context) => AppCrowned(
    child: SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTokens.dialogInset,
        AppTokens.spaceLarge,
        AppTokens.dialogInset,
        AppTokens.spaceMedium,
      ),
      child: child,
    ),
  );
}

class _Glass extends StatelessWidget {
  const _Glass({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.dialogInset),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppTokens.dialogMaxWidthCupertino,
          ),
          child: GlassContainer(
            useOwnLayer: true,
            quality: GlassQuality.premium,
            settings: sheetGlass(Theme.of(context).colorScheme),
            clipBehavior: Clip.antiAlias,
            shape: const LiquidRoundedSuperellipse(
              borderRadius: AppTokens.radiusSheetFloating,
            ),
            child: Material(
              type: MaterialType.transparency,
              child: AppDialogPanel(child: child),
            ),
          ),
        ),
      ),
    ),
  );
}
