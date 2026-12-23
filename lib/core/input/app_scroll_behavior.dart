import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';

/// The app's scrolling: a mouse drags a list as a finger does. The app runs
/// on Apple silicon Macs and on tablets with a mouse, where Flutter's own
/// behaviour leaves a click and drag doing nothing.
class AppScrollBehavior extends MaterialScrollBehavior {
  /// Creates the behaviour.
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    ...super.dragDevices,
    PointerDeviceKind.mouse,
  };
}
