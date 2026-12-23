import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Keys held with Command (a Mac or iPad keyboard) or Control, answered while
/// the route below is the one on screen, whatever has the focus.
class AppKeys extends StatefulWidget {
  /// Answers [bindings] around [child].
  const AppKeys({super.key, required this.bindings, required this.child});

  /// What each key does when pressed with Command or Control, by its place
  /// on the keyboard: an Arabic layout answers as a Latin one does.
  final Map<PhysicalKeyboardKey, VoidCallback> bindings;

  /// The content.
  final Widget child;

  @override
  State<AppKeys> createState() => _AppKeysState();
}

class _AppKeysState extends State<AppKeys> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handle);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handle);
    super.dispose();
  }

  bool _handle(KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    if (event is! KeyDownEvent ||
        !(keyboard.isMetaPressed || keyboard.isControlPressed)) {
      return false;
    }
    final action = widget.bindings[event.physicalKey];
    // Not under a sheet, a dialog or a page pushed over this one.
    if (action == null || !(ModalRoute.of(context)?.isCurrent ?? true)) {
      return false;
    }
    action();
    return true;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
