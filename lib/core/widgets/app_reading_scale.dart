import 'package:flutter/widgets.dart';

/// The size the explanatory text under it is set at, as a multiple of the
/// size its own style gives: the text size the person chose for what they
/// read. `AppReadingText` and the reading blocks (`AppReadingHeading`,
/// `AppReadingBullet`, `AppReadingQuote`) follow it; nothing else does, so the
/// rest of the page, its buttons and tiles, stays as it is. With none above,
/// the text keeps its own size.
///
/// A page whose text is already sized by the person's choice sets no scale
/// over it, or the text would be enlarged twice.
class AppReadingScale extends InheritedWidget {
  /// Sets the explanatory text in [child] at [scale] of its size.
  const AppReadingScale({super.key, required this.scale, required super.child});

  /// The multiple of each text's own size.
  final double scale;

  /// The scale above [context]; 1 when there is none.
  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppReadingScale>()?.scale ?? 1;

  /// [style] at the scale above [context]; [style] itself at 1. A style with
  /// no size of its own is scaled from the inherited text size.
  static TextStyle? apply(BuildContext context, TextStyle? style) {
    final scale = of(context);
    if (scale == 1) return style;
    final size =
        style?.fontSize ?? DefaultTextStyle.of(context).style.fontSize ?? 14;
    return (style ?? const TextStyle()).copyWith(fontSize: size * scale);
  }

  @override
  bool updateShouldNotify(AppReadingScale oldWidget) =>
      scale != oldWidget.scale;
}
