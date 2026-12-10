import 'package:material_ui/material_ui.dart';

import 'app_mark.dart';

/// The app's own snack bar: the message on the dark surface, with the app's
/// mark ahead of it, so every short word the app says looks like the app's.
/// Floating, rounded and coloured by the theme; give it an [action] to offer
/// one thing to do.
///
/// It always goes away by itself after [duration]. Flutter keeps a snack bar
/// that has an action on screen until it is dismissed, which left «Undo»
/// hanging for ever; here it is told not to persist.
class AppSnackBar extends SnackBar {
  /// Creates a snack bar saying [message].
  AppSnackBar(
    String message, {
    super.key,
    super.action,
    super.duration = const Duration(seconds: 3),
  }) : super(content: _Message(message), persist: false);
}

class _Message extends StatelessWidget {
  const _Message(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      AppMark(size: 22, color: Theme.of(context).colorScheme.inversePrimary),
      const SizedBox(width: 12),
      Expanded(child: Text(message)),
    ],
  );
}
