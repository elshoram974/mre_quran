import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/app_permission.dart';
import 'permission_warning.dart';

/// Warns when a page is opened with [feature] on and the phone does not allow
/// what it needs (see [warnIfMissing]). It looks once each time the page comes
/// on screen: not while it is a tab left behind or under another page or
/// sheet, and not when the feature is turned on there, which warns for itself.
class PermissionWatch extends ConsumerStatefulWidget {
  /// Watches [feature] around [child].
  const PermissionWatch({
    super.key,
    required this.feature,
    required this.active,
    required this.child,
  });

  /// The feature of the page.
  final PermissionFeature feature;

  /// Whether it is on; null while that is being read.
  final bool? active;

  /// The page.
  final Widget child;

  @override
  ConsumerState<PermissionWatch> createState() => _PermissionWatchState();
}

class _PermissionWatchState extends ConsumerState<PermissionWatch> {
  /// Whether this visit was looked at.
  bool _looked = false;

  /// Whether the page is on screen.
  bool _shown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _shown =
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true);
    _look();
  }

  @override
  void didUpdateWidget(PermissionWatch oldWidget) {
    super.didUpdateWidget(oldWidget);
    _look();
  }

  void _look() {
    if (!_shown) {
      _looked = false;
      return;
    }
    final active = widget.active;
    if (_looked || active == null) return;
    _looked = true;
    if (!active) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || !_shown) return;
      await warnIfMissing(context, ref, widget.feature);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
