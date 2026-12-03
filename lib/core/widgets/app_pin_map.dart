import 'dart:async';

import 'package:flutter_map/flutter_map.dart' as osm;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google;
import 'package:latlong2/latlong.dart' as ll;
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../l10n/l10n.dart';
import '../links/link_opener.dart';
import '../maps/map_services.dart';
import '../theme/app_tokens.dart';
import 'app_map_pin.dart';

/// A point on the earth, in degrees.
typedef MapPoint = ({double latitude, double longitude});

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
  });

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

class _AppPinMapState extends ConsumerState<AppPinMap> {
  final Completer<google.GoogleMapController> _google = Completer();
  final osm.MapController _osm = osm.MapController();
  bool? _usesGoogle;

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
    _osm.dispose();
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
      widget.onMove?.call(point);
      widget.onIdle?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final available = ref.watch(googleMapsAvailableProvider).value;
    _usesGoogle = available;
    return Stack(
      children: [
        RepaintBoundary(
          // No map for the moment the phone is asked which it can draw.
          child: switch (available) {
            null => const SizedBox.expand(),
            true => _googleMap(),
            false => _osmMap(context),
          },
        ),
        const IgnorePointer(child: Center(child: AppMapPin())),
      ],
    );
  }

  Widget _googleMap() => google.GoogleMap(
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
    onMapCreated: (controller) {
      if (!_google.isCompleted) _google.complete(controller);
    },
    onCameraMoveStarted: widget.onMoveStarted,
    onCameraMove: (position) => widget.onMove?.call((
      latitude: position.target.latitude,
      longitude: position.target.longitude,
    )),
    onCameraIdle: widget.onIdle,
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
        interactionOptions: const osm.InteractionOptions(
          flags: osm.InteractiveFlag.all & ~osm.InteractiveFlag.rotate,
        ),
        onMapEvent: (event) {
          switch (event) {
            case osm.MapEventMoveStart():
              widget.onMoveStarted?.call();
            case osm.MapEventMoveEnd() ||
                osm.MapEventFlingAnimationEnd() ||
                osm.MapEventDoubleTapZoomEnd() ||
                osm.MapEventScrollWheelZoom():
              widget.onIdle?.call();
            default:
          }
        },
        onPositionChanged: (camera, hasGesture) {
          if (hasGesture) {
            widget.onMove?.call((
              latitude: camera.center.latitude,
              longitude: camera.center.longitude,
            ));
          }
        },
      ),
      children: [
        osm.TileLayer(
          urlTemplate: AppConfig.osmTiles,
          userAgentPackageName: AppConfig.androidPackage,
          tileProvider: ref.watch(mapTileProviderProvider),
        ),
        // The map's makers are credited, as its licence asks.
        osm.SimpleAttributionLayer(
          backgroundColor: scheme.surface.withValues(
            alpha: AppTokens.mapCreditOpacity,
          ),
          foregroundColor: scheme.onSurface,
          builder: (context) => InkWell(
            onTap: () => openLinkOrSay(context, ref, AppConfig.osmCopyright),
            child: Padding(
              padding: const EdgeInsetsDirectional.all(AppTokens.spaceTiny),
              child: Text(context.l10n.mosquesAttribution),
            ),
          ),
        ),
      ],
    );
  }
}
