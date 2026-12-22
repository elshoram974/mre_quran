import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_pin_map.dart';
import 'mosque_map_controls.dart';

/// The map on a page of its own, where the person moves the pin and
/// confirms; the point under the pin goes back to the page that opened it
/// (`context.pop`), and a way back without confirming returns nothing.
class MosqueMapPage extends ConsumerStatefulWidget {
  /// Creates the page, the map first over [initial].
  const MosqueMapPage({super.key, required this.initial});

  /// Where the map first stands.
  final MapPoint initial;

  @override
  ConsumerState<MosqueMapPage> createState() => _MosqueMapPageState();
}

class _MosqueMapPageState extends ConsumerState<MosqueMapPage> {
  final AppPinMapController _map = AppPinMapController();
  late MapPoint _at = widget.initial;
  bool _locating = false;

  Future<void> _locate() async {
    if (_locating) return;
    setState(() => _locating = true);
    final point = await readPlaceForMap(context, ref, retry: _locate);
    if (!mounted) return;
    setState(() => _locating = false);
    if (point == null) return;
    _at = point;
    await _map.moveTo(point, mosqueMapZoom);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppPageScaffold(
      title: l10n.mosqueMapTitle,
      loading: _locating,
      scrollEdge: false,
      // Below the floating iOS bar: nothing here scrolls under it.
      body: SafeArea(
        bottom: false,
        left: false,
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: AppPinMap(
                initial: widget.initial,
                zoom: mosqueMapZoom,
                controller: _map,
                onMove: (target) => _at = target,
                hint: l10n.mosqueAddPinHint,
                actions: [
                  AppMapAction(
                    icon: Icons.my_location,
                    tooltip: l10n.mosqueMyLocation,
                    onPressed: _locating ? null : _locate,
                  ),
                ],
              ),
            ),
            MosqueBottomBar(
              child: FilledButton.icon(
                onPressed: () => context.pop(_at),
                icon: const Icon(Icons.check),
                label: Text(l10n.mosqueMapConfirm),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
