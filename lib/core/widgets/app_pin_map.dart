import 'dart:async';

import 'package:flutter_map/flutter_map.dart' as osm;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google;
import 'package:latlong2/latlong.dart' as ll;
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../l10n/l10n.dart';
import '../maps/map_services.dart';
import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';
import 'app_map_credit.dart';
import 'app_map_pin.dart';
import 'app_shimmer.dart';

/// A point on the earth, in degrees.
typedef MapPoint = ({double latitude, double longitude});

/// A button over an [AppPinMap], beside its zoom buttons.
@immutable
class AppMapAction {
  /// Creates the button; [onPressed] is null while it cannot be used.
  const AppMapAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  }) : primary = false,
       busy = false;

  /// The way to where the person is: the map's floating button, larger and
  /// filled with the accent so it is found at once, with a spinner while
  /// [busy] asking the phone.
  const AppMapAction.myLocation({
    required this.tooltip,
    required this.onPressed,
    this.busy = false,
  }) : icon = Icons.my_location,
       primary = true;

  /// Its glyph.
  final IconData icon;

  /// What it does, in words, which a screen reader says too.
  final String tooltip;

  /// What a tap does.
  final VoidCallback? onPressed;

  /// Whether it is the map's main button.
  final bool primary;

  /// Whether it is at work: it shows a spinner and takes no tap.
  final bool busy;

  /// Its width and height.
  double get side => primary ? AppTokens.mapMainTarget : AppTokens.minTarget;
}

/// Moves an [AppPinMap] from outside it.
class AppPinMapController {
  _AppPinMapState? _map;

  /// Moves the map so [point] is under the pin, at [zoom]; smoothly unless
  /// animations are off.
  Future<void> moveTo(MapPoint point, double zoom) async =>
      _map?._moveTo(point, zoom);
}

/// A map with a pin fixed at its middle: the person moves the map until
/// the pin is on the place they mean.
///
/// It is Google's map where Google Play services is on the phone, and
/// OpenStreetMap's elsewhere (a Huawei phone, say: D-113); the screens that
/// use it never know which. Only what choosing a point needs is drawn: no
/// 3D buildings, indoor maps, traffic, tilt or rotation.
///
/// Everything over the map is laid out here, so nothing covers anything
/// else on any phone, in either direction, at any size: the [hint] at the
/// top, the zoom buttons (the map's own, which sat where a page's buttons
/// went, are off) and the [actions] at the bottom end, and a strip along the
/// foot left clear for the map maker's logo and credit. A map too short for
/// all of it drops the hint first, then the zoom buttons (pinching still
/// zooms), then the actions it has no room for.
class AppPinMap extends ConsumerStatefulWidget {
  /// Creates the map, first over [initial] at [zoom].
  const AppPinMap({
    super.key,
    required this.initial,
    required this.zoom,
    this.controller,
    this.onMoveStarted,
    this.onMove,
    this.onIdle,
    this.hint,
    this.actions = const [],
    this.route,
    this.underPin,
  }) : preview = false;

  /// A picture of where [initial] is: the pin and the map, with nothing to
  /// press or drag. Give it a key of the place, so a new place draws it anew.
  const AppPinMap.preview({
    super.key,
    required this.initial,
    required this.zoom,
    this.route,
    this.underPin,
  }) : preview = true,
       controller = null,
       onMoveStarted = null,
       onMove = null,
       onIdle = null,
       hint = null,
       actions = const [];

  /// Whether it only shows a place.
  final bool preview;

  /// Lines to draw from the point under the pin, asked again as the map
  /// moves; none when null.
  final List<List<MapPoint>> Function(MapPoint from)? route;

  /// Drawn at the point, beneath the pin; it takes no touch.
  final Widget? underPin;

  /// Words at the top saying what to do with the map; none when null.
  final String? hint;

  /// Buttons at the bottom end, the last nearest the bottom.
  final List<AppMapAction> actions;

  /// Where the map first stands.
  final MapPoint initial;

  /// How close it first is: 1 shows the world, 18 a building.
  final double zoom;

  /// Moves it from outside.
  final AppPinMapController? controller;

  /// Called when the map starts to move.
  final VoidCallback? onMoveStarted;

  /// Called as it moves, with the point under the pin.
  final ValueChanged<MapPoint>? onMove;

  /// Called when it comes to rest.
  final VoidCallback? onIdle;

  @override
  ConsumerState<AppPinMap> createState() => _AppPinMapState();
}

class _AppPinMapState extends ConsumerState<AppPinMap>
    with AutomaticKeepAliveClientMixin {
  final Completer<google.GoogleMapController> _google = Completer();
  final osm.MapController _osm = osm.MapController();
  bool? _usesGoogle;

  /// The point under the pin, for the [AppPinMap.route] from it.
  late final ValueNotifier<MapPoint> _centre = ValueNotifier(widget.initial);

  /// Where Google's map last said it was.
  late MapPoint _target = widget.initial;

  /// Whether the map is moving, which lifts the pin.
  final ValueNotifier<bool> _moving = ValueNotifier(false);

  void _moveStarted() {
    _moving.value = true;
    widget.onMoveStarted?.call();
  }

  void _rested() {
    _moving.value = false;
    if (_usesGoogle ?? false) _centre.value = _target;
    widget.onIdle?.call();
  }

  /// Whether the page has come in. Google's map is a view of the phone's own,
  /// and one made while its page is still sliding in makes the slide stutter.
  bool _shown = false;
  bool _asked = false;
  ModalRoute<Object?>? _route;
  Animation<double>? _transition;

  /// Whether the list under a preview is being scrolled, waited on.
  ValueNotifier<bool>? _scrolling;

  /// A preview's picture, once made, stays while its page does: made again
  /// each time it scrolled back into view, the list stopped for it.
  @override
  bool get wantKeepAlive => widget.preview && _shown;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    _route = ModalRoute.of(context);
    _showWhenIn();
  }

  void _showWhenIn() {
    if (!mounted) return;
    final route = _route;
    // A route is first built offstage, and its animation then reads as
    // complete: wait until it is on screen.
    if (route != null && route.offstage) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showWhenIn());
      return;
    }
    final transition = route?.animation;
    if (transition == null || transition.isCompleted) {
      _showWhenStill();
      return;
    }
    _transition = transition..addStatusListener(_onTransition);
  }

  void _onTransition(AnimationStatus status) {
    if (!status.isCompleted) return;
    _transition?.removeStatusListener(_onTransition);
    _transition = null;
    _showWhenStill();
  }

  /// Google's map is made on the phone's main thread, which a list being
  /// scrolled would stutter on: a preview waits for the list to rest.
  void _showWhenStill() {
    if (!mounted || _shown) return;
    final scrolling = widget.preview
        ? Scrollable.maybeOf(context)?.position.isScrollingNotifier
        : null;
    if (scrolling != null && scrolling.value) {
      _scrolling = scrolling..addListener(_onScroll);
      return;
    }
    setState(() => _shown = true);
    updateKeepAlive();
  }

  void _onScroll() {
    if (_scrolling?.value ?? false) return;
    _stopWatching();
    _showWhenStill();
  }

  void _stopWatching() {
    _scrolling?.removeListener(_onScroll);
    _scrolling = null;
  }

  @override
  void initState() {
    super.initState();
    widget.controller?._map = this;
  }

  @override
  void didUpdateWidget(AppPinMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._map = null;
      widget.controller?._map = this;
    }
  }

  @override
  void dispose() {
    if (widget.controller?._map == this) widget.controller?._map = null;
    _transition?.removeStatusListener(_onTransition);
    _stopWatching();
    _osm.dispose();
    _moving.dispose();
    _centre.dispose();
    super.dispose();
  }

  Future<void> _moveTo(MapPoint point, double zoom) async {
    final still = MediaQuery.disableAnimationsOf(context);
    if (_usesGoogle ?? true) {
      final controller = await _google.future;
      final update = google.CameraUpdate.newLatLngZoom(
        google.LatLng(point.latitude, point.longitude),
        zoom,
      );
      await (still
          ? controller.moveCamera(update)
          : controller.animateCamera(update));
    } else {
      _osm.move(ll.LatLng(point.latitude, point.longitude), zoom);
      _centre.value = point;
      widget.onMove?.call(point);
      _rested();
    }
  }

  /// The closest and farthest the zoom buttons go: OpenStreetMap's tiles
  /// end at 19.
  static const double _closest = 19;
  static const double _farthest = 2;

  /// Zooms in one step ([by] 1) or out ([by] -1), about the pin.
  Future<void> _zoom(int by) async {
    if (_usesGoogle ?? true) {
      final controller = await _google.future;
      final update = by > 0
          ? google.CameraUpdate.zoomIn()
          : google.CameraUpdate.zoomOut();
      if (!mounted) return;
      await (MediaQuery.disableAnimationsOf(context)
          ? controller.moveCamera(update)
          : controller.animateCamera(update));
    } else {
      final camera = _osm.camera;
      _osm.move(
        camera.center,
        (camera.zoom + by).clamp(_farthest, _closest).toDouble(),
      );
      _rested();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final available = ref.watch(googleMapsAvailableProvider).value;
    _usesGoogle = available;
    final l10n = context.l10n;
    final hint = widget.hint;
    return Stack(
      children: [
        RepaintBoundary(
          // No map for the moment the phone is asked which it can draw, and
          // none of Google's while the page is still coming in or, for a
          // preview, being scrolled: a preview shimmers meanwhile, so its room
          // does not read as empty.
          child: switch (available) {
            true when _shown => ValueListenableBuilder<MapPoint>(
              valueListenable: _centre,
              builder: (context, centre, _) => _googleMap(context, centre),
            ),
            false => _osmMap(context),
            // Not while the phone is still being asked which map it can draw:
            // a shimmer with no end in sight would never settle.
            true when widget.preview => const AppShimmer(
              child: SkeletonBox(height: double.infinity, radius: 0),
            ),
            _ => const SizedBox.expand(),
          },
        ),
        if (widget.underPin case final mark?)
          IgnorePointer(child: Center(child: mark)),
        IgnorePointer(
          child: Center(
            child: ValueListenableBuilder<bool>(
              valueListenable: _moving,
              builder: (context, moving, _) => AppMapPin(lifted: moving),
            ),
          ),
        ),
        // One column over the map: nothing in it can lie over another, and
        // its empty room lets touches through to the map.
        if (!widget.preview)
          Padding(
            padding: const EdgeInsetsDirectional.all(AppTokens.spaceSmall),
            child: LayoutBuilder(
              builder: (context, box) => box.maxHeight < AppTokens.mapLogoRoom
                  ? const SizedBox.shrink()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (hint != null &&
                            box.maxHeight >= AppTokens.mapHintRoom)
                          // The hint ends above the pin, which stands at the
                          // middle: its text grows only so far, and is cut
                          // short rather than lie over it.
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight:
                                  box.maxHeight / 2 -
                                  AppTokens.minTarget -
                                  AppTokens.mapPinLift,
                            ),
                            child: IgnorePointer(
                              child: Center(
                                heightFactor: 1,
                                child: MediaQuery.withClampedTextScaling(
                                  maxScaleFactor: AppTokens.chromeTextScaleMax,
                                  child: _MapHint(hint),
                                ),
                              ),
                            ),
                          ),
                        Expanded(
                          child: _MapButtons(
                            zoom: [
                              AppMapAction(
                                icon: Icons.add,
                                tooltip: l10n.mapZoomIn,
                                onPressed: available == null
                                    ? null
                                    : () => _zoom(1),
                              ),
                              AppMapAction(
                                icon: Icons.remove,
                                tooltip: l10n.mapZoomOut,
                                onPressed: available == null
                                    ? null
                                    : () => _zoom(-1),
                              ),
                            ],
                            actions: widget.actions,
                          ),
                        ),
                        const SizedBox(height: AppTokens.mapLogoRoom),
                      ],
                    ),
            ),
          ),
      ],
    );
  }

  Widget _googleMap(BuildContext context, MapPoint centre) => google.GoogleMap(
    polylines: {
      for (final (index, line) in (widget.route?.call(centre) ?? []).indexed)
        google.Polyline(
          polylineId: google.PolylineId('route$index'),
          color: Theme.of(context).colorScheme.primary,
          width: AppTokens.mapLineWidth.round(),
          points: [
            for (final point in line)
              google.LatLng(point.latitude, point.longitude),
          ],
        ),
    },
    initialCameraPosition: google.CameraPosition(
      target: google.LatLng(widget.initial.latitude, widget.initial.longitude),
      zoom: widget.zoom,
    ),
    buildingsEnabled: false,
    indoorViewEnabled: false,
    tiltGesturesEnabled: false,
    rotateGesturesEnabled: false,
    compassEnabled: false,
    mapToolbarEnabled: false,
    myLocationButtonEnabled: false,
    // The map's own zoom buttons sat where a page's buttons went, on one side
    // in English and the other in Arabic; the map draws its own instead.
    zoomControlsEnabled: false,
    scrollGesturesEnabled: !widget.preview,
    zoomGesturesEnabled: !widget.preview,
    // Android draws a still picture of the map for a preview, far lighter.
    liteModeEnabled:
        widget.preview && Theme.of(context).platform == TargetPlatform.android,
    onMapCreated: (controller) {
      if (!_google.isCompleted) _google.complete(controller);
    },
    style: Theme.of(context).brightness == Brightness.dark
        ? AppPalette.darkMapStyle
        : null,
    onCameraMoveStarted: _moveStarted,
    onCameraMove: (position) {
      final MapPoint target = (
        latitude: position.target.latitude,
        longitude: position.target.longitude,
      );
      _target = target;
      // Without a route, a move builds nothing again.
      if (widget.route != null) _centre.value = target;
      widget.onMove?.call(target);
    },
    onCameraIdle: _rested,
  );

  Widget _osmMap(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return osm.FlutterMap(
      mapController: _osm,
      options: osm.MapOptions(
        initialCenter: ll.LatLng(
          widget.initial.latitude,
          widget.initial.longitude,
        ),
        initialZoom: widget.zoom,
        backgroundColor: scheme.surfaceContainerHighest,
        interactionOptions: osm.InteractionOptions(
          flags: widget.preview
              ? osm.InteractiveFlag.none
              : osm.InteractiveFlag.all & ~osm.InteractiveFlag.rotate,
        ),
        onMapEvent: (event) {
          switch (event) {
            case osm.MapEventMoveStart():
              _moveStarted();
            case osm.MapEventMoveEnd() ||
                osm.MapEventFlingAnimationEnd() ||
                osm.MapEventDoubleTapZoomEnd() ||
                osm.MapEventScrollWheelZoom():
              _rested();
            default:
          }
        },
        onPositionChanged: (camera, hasGesture) {
          final MapPoint target = (
            latitude: camera.center.latitude,
            longitude: camera.center.longitude,
          );
          _centre.value = target;
          if (hasGesture) widget.onMove?.call(target);
        },
      ),
      children: [
        osm.TileLayer(
          urlTemplate: AppConfig.osmTiles,
          userAgentPackageName: AppConfig.androidPackage,
          tileProvider: ref.watch(mapTileProviderProvider),
          tileBuilder: scheme.brightness == Brightness.dark
              ? osm.darkModeTileBuilder
              : null,
        ),
        if (widget.route case final route?)
          ValueListenableBuilder<MapPoint>(
            valueListenable: _centre,
            builder: (context, centre, _) => osm.PolylineLayer(
              polylines: [
                for (final line in route(centre))
                  osm.Polyline(
                    color: scheme.primary,
                    strokeWidth: AppTokens.mapLineWidth,
                    points: [
                      for (final point in line)
                        ll.LatLng(point.latitude, point.longitude),
                    ],
                  ),
              ],
            ),
          ),
        // The map's makers are credited, as its licence asks.
        Align(
          alignment: AlignmentDirectional.bottomStart,
          // A preview takes no press, so it says the words outright.
          child: widget.preview
              ? const AppMapCredit.open()
              : const AppMapCredit(),
        ),
      ],
    );
  }
}

/// The map's buttons at its bottom end: the zoom buttons, then [actions],
/// as many as there is room for. With too little height for one column the
/// zoom buttons stand in a second, where the map is wide enough, or are left
/// out; the actions that still do not fit are left out last.
class _MapButtons extends StatelessWidget {
  const _MapButtons({required this.zoom, required this.actions});

  final List<AppMapAction> zoom;
  final List<AppMapAction> actions;

  /// The height [column] takes, its gaps included.
  static double _height(List<AppMapAction> column) => column.isEmpty
      ? 0
      : column.fold<double>(0, (sum, action) => sum + action.side) +
            AppTokens.spaceSmall * (column.length - 1);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final all = [...zoom, ...actions];
      final List<List<AppMapAction>> columns;
      if (_height(all) <= box.maxHeight) {
        columns = [all];
      } else if (_height(zoom) <= box.maxHeight &&
          _height(actions) <= box.maxHeight &&
          box.maxWidth >= AppTokens.mapTwoColumnsWidth) {
        columns = [zoom, actions];
      } else {
        var count = actions.length;
        while (count > 0 &&
            _height(actions.sublist(0, count)) > box.maxHeight) {
          count--;
        }
        columns = [actions.sublist(0, count)];
      }
      return Align(
        alignment: AlignmentDirectional.bottomEnd,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (index, column) in columns.indexed)
              if (column.isNotEmpty)
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: index == 0 ? 0 : AppTokens.spaceSmall,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (row, action) in column.indexed)
                        Padding(
                          padding: EdgeInsetsDirectional.only(
                            top: row == 0 ? 0 : AppTokens.spaceSmall,
                          ),
                          child: AppMapButton(action),
                        ),
                    ],
                  ),
                ),
          ],
        ),
      );
    },
  );
}

/// A round button over the map, at least the size of a finger's touch.
class AppMapButton extends StatelessWidget {
  /// Draws [action].
  const AppMapButton(this.action, {super.key});

  /// What it shows and does.
  /// What it shows and does.
  final AppMapAction action;

  @override
  Widget build(BuildContext context) {
    final size = Size.square(action.side);
    if (!action.primary) {
      return IconButton.filledTonal(
        onPressed: action.onPressed,
        tooltip: action.tooltip,
        style: IconButton.styleFrom(
          minimumSize: size,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: Icon(action.icon),
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return IconButton.filled(
      onPressed: action.busy ? null : action.onPressed,
      tooltip: action.tooltip,
      style: IconButton.styleFrom(
        minimumSize: size,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        // Said outright: the theme's icon colour would grey the glyph.
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        // Still the accent while at work: the spinner in it says why it
        // takes no tap.
        disabledBackgroundColor: action.busy ? scheme.primary : null,
        elevation: AppTokens.mapButtonElevation,
        shadowColor: scheme.shadow,
      ),
      icon: action.busy
          ? SizedBox.square(
              dimension: AppTokens.iconSmall,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: scheme.onPrimary,
              ),
            )
          : Icon(action.icon),
    );
  }
}

/// What to do with the map, in a small card at its top.
class _MapHint extends StatelessWidget {
  const _MapHint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: AppTokens.mapCreditOpacity),
        borderRadius: BorderRadius.circular(AppTokens.radiusField),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppTokens.spaceMedium,
          vertical: AppTokens.spaceSmall,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.pan_tool_alt_outlined,
              size: AppTokens.iconSmall,
              color: scheme.primary,
            ),
            const SizedBox(width: AppTokens.spaceSmall),
            Flexible(
              child: Text(
                text,
                style: Theme.of(context).textTheme.labelLarge,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
