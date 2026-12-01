import 'package:flutter/widgets.dart';

/// Gives a search page's field the focus once the page's route has finished
/// coming in, instead of as the page's first frame is drawn.
///
/// A field focused at once brings the keyboard up during the route's
/// transition. While the keyboard rises the window shrinks at every frame,
/// and the page underneath, still drawn as the new one comes in, is laid out
/// again each time: on the Mushaf, every visible page. Once the transition is
/// over the page underneath is no longer laid out, so the keyboard then costs
/// only the search page. Without a transition (none, or animations turned
/// off) the field takes the focus at once.
///
/// Give [searchFocus] to the field, and do not set its `autofocus`.
mixin FocusWhenShown<T extends StatefulWidget> on State<T> {
  /// The search field's focus node.
  final FocusNode searchFocus = FocusNode();

  ModalRoute<Object?>? _route;
  Animation<double>? _transition;
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    _route = ModalRoute.of(context);
    _focusWhenIn();
  }

  void _focusWhenIn() {
    if (!mounted) return;
    final route = _route;
    // A route is first built offstage, to measure its heroes, and its
    // animation then reads as complete: wait until it is on screen.
    if (route != null && route.offstage) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _focusWhenIn());
      return;
    }
    final transition = route?.animation;
    if (transition == null || transition.isCompleted) {
      searchFocus.requestFocus();
      return;
    }
    _transition = transition..addStatusListener(_onTransition);
  }

  void _onTransition(AnimationStatus status) {
    if (!status.isCompleted) return;
    _transition?.removeStatusListener(_onTransition);
    _transition = null;
    if (mounted) searchFocus.requestFocus();
  }

  @override
  void dispose() {
    _transition?.removeStatusListener(_onTransition);
    searchFocus.dispose();
    super.dispose();
  }
}
