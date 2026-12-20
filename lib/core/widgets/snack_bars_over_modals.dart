import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Watches the root navigator for what lies over the page: sheets, dialogs
/// and menus ([PopupRoute]).
class ModalRoutes extends NavigatorObserver {
  final Set<Route<dynamic>> _modals = {};
  final ValueNotifier<bool> _open = ValueNotifier(false);

  /// Whether any of them is open.
  ValueListenable<bool> get open => _open;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute) _modals.add(route);
    _tell();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _modals.remove(route);
    _tell();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _modals.remove(route);
    _tell();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _modals.remove(oldRoute);
    if (newRoute is PopupRoute) _modals.add(newRoute);
    _tell();
  }

  void _tell() {
    // A page change drops routes while the navigator builds, when nothing
    // may be rebuilt: said once the frame is done.
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      scheduler.addPostFrameCallback((_) => _open.value = _modals.isNotEmpty);
    } else {
      _open.value = _modals.isNotEmpty;
    }
  }
}

/// Shows the snack bar above sheets and dialogs too.
///
/// A snack bar is drawn by the page's `Scaffold`, so whatever lies over the
/// page covers it. While something does ([ModalRoutes.open]), a clear
/// `Scaffold` over the whole app shows the same snack bar on top, and takes
/// no touch but the snack bar's own. With nothing open the page shows it as
/// ever, above its own bars.
class SnackBarsOverModals extends StatelessWidget {
  /// Creates the layer over [child], the app's navigator.
  const SnackBarsOverModals({
    super.key,
    required this.modals,
    required this.child,
  });

  /// What is open over the page.
  final ModalRoutes modals;

  /// The app below.
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      child,
      ValueListenableBuilder<bool>(
        valueListenable: modals.open,
        builder: (context, open, _) => open
            ? const _OnlySnackBarTouches(
                child: Scaffold(backgroundColor: Colors.transparent),
              )
            : const SizedBox.shrink(),
      ),
    ],
  );
}

class _OnlySnackBarTouches extends SingleChildRenderObjectWidget {
  const _OnlySnackBarTouches({required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderOnlySnackBarTouches();
}

class _RenderOnlySnackBarTouches extends RenderProxyBox {
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    // The Scaffold's own surface would take every touch from what is below.
    // Only a snack bar brings a gesture handler here: its swipe, around its
    // words and its button.
    final probe = BoxHitTestResult();
    if (!super.hitTest(probe, position: position) ||
        !probe.path.any(
          (entry) => entry.target is RenderSemanticsGestureHandler,
        )) {
      return false;
    }
    return super.hitTest(result, position: position);
  }
}
