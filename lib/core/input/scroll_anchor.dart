import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps a mouse wheel's events where the pointer is.
///
/// Flutter on iOS, a Mac's "Designed for iPad" run included, moves the
/// reported position by the scroll distance on every wheel event, so it soon
/// leaves the list under the mouse and the list stops
/// (flutter/flutter#190484). Remove once that is fixed.
class ScrollAnchor {
  Offset? _pointer;
  final Set<int> _wheels = {};

  /// [event] as it should be delivered.
  PointerEvent place(PointerEvent event) {
    if (event is PointerScrollEvent ||
        event is PointerScrollInertiaCancelEvent) {
      _wheels.add(event.device);
      final pointer = _pointer;
      return pointer == null ? event : event.copyWith(position: pointer);
    }
    // Only the mouse itself says where it is: not a finger, and not the
    // hovers made up for the wheel. It stays known after the mouse is
    // reported gone, which a Mac does as the wheel starts.
    if (!event.synthesized &&
        !_wheels.contains(event.device) &&
        event.kind == PointerDeviceKind.mouse &&
        event.position != Offset.zero &&
        (event is PointerHoverEvent ||
            event is PointerMoveEvent ||
            event is PointerDownEvent)) {
      _pointer = event.position;
    }
    return event;
  }
}

/// The app's binding on iOS: the usual one, with [ScrollAnchor] on the way in.
class IosBinding extends WidgetsFlutterBinding {
  final ScrollAnchor _anchor = ScrollAnchor();

  static IosBinding? _instance;

  /// Starts the binding the app runs on: this one on iOS, the usual one
  /// elsewhere. Call it in place of [WidgetsFlutterBinding.ensureInitialized].
  static void start() {
    // A test's binding is already there, and a second one cannot be made.
    if (defaultTargetPlatform == TargetPlatform.iOS &&
        BindingBase.debugBindingType() == null) {
      _instance ??= IosBinding();
    } else {
      WidgetsFlutterBinding.ensureInitialized();
    }
  }

  @override
  void handlePointerEvent(PointerEvent event) =>
      super.handlePointerEvent(_anchor.place(event));
}
