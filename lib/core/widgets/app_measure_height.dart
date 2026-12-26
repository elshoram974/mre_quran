import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Tells [onHeight] how tall [child] was laid out, during the layout.
class AppMeasureHeight extends SingleChildRenderObjectWidget {
  /// Creates the measure around [child].
  const AppMeasureHeight({super.key, required this.onHeight, super.child});

  /// Hears the height.
  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasureHeight(onHeight);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderMeasureHeight)
        ..onHeight = onHeight
        ..markNeedsLayout();
}

class _RenderMeasureHeight extends RenderProxyBox {
  _RenderMeasureHeight(this.onHeight);

  ValueChanged<double> onHeight;

  @override
  void performLayout() {
    super.performLayout();
    onHeight(size.height);
  }
}
