import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../diagnostics/app_logger.dart';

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
    return await const MethodChannel('net.mrecode.mre_quran/maps')
            .invokeMethod<bool>('googleMapsAvailable') ??
        true;
  } on Object catch (error) {
    AppLogger.debug('Map services check failed: ${error.runtimeType}');
    return true;
  }
}

/// Where OpenStreetMap's map tiles are fetched from. Tests override it with
/// tiles that need no network.
final mapTileProviderProvider = Provider<TileProvider>(
  (ref) => NetworkTileProvider(),
);
