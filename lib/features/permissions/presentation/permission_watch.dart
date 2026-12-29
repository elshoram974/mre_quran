import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/permission_providers.dart';
import '../domain/app_permission.dart';
import 'permission_warning.dart';

/// Warns when a page is opened with [feature] on and the phone does not allow
/// what it needs (see [warnIfMissing]). It looks once each time the page comes
/// on screen: not while it is a tab left behind or under another page or
/// sheet, and not when the feature is turned on there, which warns for itself.
///
/// When the person comes back from putting one thing right, it asks for the
/// next that is still missing, one at a time, until they say «later».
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

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _goOn);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _goOn() {
    final warnings = ref.read(permissionWarningsProvider);
    final next = warnings.next;
    if (!_shown || next == null || next.feature != widget.feature) return;
    warnings.next = null;
    unawaited(
      warnIfMissing(
        context,
        ref,
        widget.feature,
        turnedOn: true,
        said: next.said,
      ),
    );
  }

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
