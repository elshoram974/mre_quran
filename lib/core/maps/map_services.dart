import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../diagnostics/app_logger.dart';

const MethodChannel _channel = MethodChannel('net.mrecode.mre_quran/maps');

/// What a request to Google's Places API carries: the app's Maps key, and the
/// headers that show the request comes from this app, which a key restricted
/// to it asks for.
typedef PlacesAccess = ({String key, Map<String, String> headers});

/// Reads [PlacesAccess] from the platform, which holds the key the maps are
/// drawn with (`assets/config/google_maps.local.json`); null when the
/// build has none.
Future<PlacesAccess?> readPlacesAccess() async {
  try {
    final values = await _channel.invokeMapMethod<String, String>(
      'placesAccess',
    );
    final key = values?['key'] ?? '';
    if (values == null || key.isEmpty) return null;
    return (
      key: key,
      headers: {
        'X-Ios-Bundle-Identifier': ?values['bundle'],
        'X-Android-Package': ?values['package'],
        'X-Android-Cert': ?values['cert'],
      },
    );
  } on Object catch (error) {
    AppLogger.debug('Maps key not read: ${error.runtimeType}');
    return null;
  }
}

/// Whether Google's maps can be drawn on this phone. They need Google Play
/// services, which phones sold without Google's apps lack (Huawei's since
/// 2019, many sold in China): those draw OpenStreetMap's map (D-113).
///
/// Asked of Android once; iOS always has them. When the answer cannot be
/// had, Google's are assumed, as before. Tests override it.
final googleMapsAvailableProvider = FutureProvider<bool>(
  (ref) => detectGoogleServices(),
);

/// Whether the phone has Google Play services, as
/// [googleMapsAvailableProvider] answers it. Read on the device.
Future<bool> detectGoogleServices() async {
  if (defaultTargetPlatform != TargetPlatform.android) return true;
  try {
    return await _channel.invokeMethod<bool>('googleMapsAvailable') ?? true;
  } on Object catch (error) {
    AppLogger.debug('Map services check failed: ${error.runtimeType}');
    return true;
  }
}

/// Where OpenStreetMap's map tiles are fetched from. Tests override it with
/// tiles that need no network.
///
/// A tile that cannot be had (no connection, the server refusing) is left
/// blank and asked for again when next shown; left to throw, each one was
/// reported to Crashlytics as a crash.
final mapTileProviderProvider = Provider<TileProvider>(
  (ref) => NetworkTileProvider(silenceExceptions: true),
);
