import 'dart:async';

import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import 'loading_sign.dart';

/// Shows [child], a loading placeholder, only once [after] has passed, so a
/// wait shorter than that shows no loader at all (UI rules, 5.7). Until
/// then it takes no room.
class AppLate extends StatefulWidget {
  /// Creates the delay around [child].
  const AppLate({
    super.key,
    required this.child,
    this.after = AppTokens.loaderDelay,
  });

  /// The placeholder.
  final Widget child;

  /// How long to wait before showing it.
  final Duration after;

  @override
  State<AppLate> createState() => _AppLateState();
}

class _AppLateState extends State<AppLate> {
  late final Timer _timer;
  bool _due = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.after, () {
      if (mounted) setState(() => _due = true);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      LoadingSign(child: _due ? widget.child : const SizedBox.shrink());
}
