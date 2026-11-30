import 'dart:async';

import 'package:flutter/widgets.dart';

/// One clock for every countdown under it, which ticks on each whole second
/// while they can be seen.
///
/// Each countdown used to keep a periodic timer of its own: a timer does not
/// know that its tab is out of sight, so the prayer page went on rebuilding up
/// to four times a second while the person read the Mushaf. This clock stops
/// while [TickerMode] is off (the shell turns it off for the tabs out of
/// sight) and while the app is in the background, and starts again, at once,
/// when it comes back. Only the widgets that call [SecondClock.watch] rebuild
/// on a tick.
class SecondClock extends StatefulWidget {
  /// Creates the clock over [child].
  const SecondClock({super.key, required this.child});

  /// The part of the page whose countdowns follow the clock.
  final Widget child;

  /// Rebuilds the calling widget on every tick of the nearest clock. Without
  /// one above it, it does nothing.
  static void watch(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SecondTick>();

  @override
  State<SecondClock> createState() => _SecondClockState();
}

class _SecondClockState extends State<SecondClock> {
  final ValueNotifier<int> _ticks = ValueNotifier<int>(0);
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  bool _visible = true;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    _lifecycle = AppLifecycleListener(
      onResume: () => _setForeground(true),
      onInactive: () => _setForeground(true),
      onHide: () => _setForeground(false),
      onPause: () => _setForeground(false),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
    _update();
  }

  void _setForeground(bool foreground) {
    if (_foreground == foreground) return;
    _foreground = foreground;
    _update();
  }

  /// Runs the clock while it can be seen, else stops it. Coming back it
  /// ticks at once, so no countdown shows a stale time.
  void _update() {
    final run = _visible && _foreground;
    if (run == (_timer != null)) return;
    _timer?.cancel();
    // Not ticked here: this can run while the tree builds.
    _timer = run ? Timer(Duration.zero, _tick) : null;
  }

  void _tick() {
    _ticks.value++;
    // Next at the whole second, so every countdown turns together and in
    // step with the phone's clock.
    final wait = Duration.millisecondsPerSecond - DateTime.now().millisecond;
    _timer = Timer(Duration(milliseconds: wait), _tick);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    _ticks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _SecondTick(notifier: _ticks, child: widget.child);
}

class _SecondTick extends InheritedNotifier<ValueNotifier<int>> {
  const _SecondTick({required super.notifier, required super.child});
}
