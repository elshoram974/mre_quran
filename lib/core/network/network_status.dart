import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How the phone reaches the internet now.
enum NetworkKind {
  /// Wi-Fi or a cable.
  wifi,

  /// Mobile data, which the person may pay for.
  mobile,

  /// No connection.
  offline,

  /// It cannot be told (a VPN alone, or the platform did not answer).
  unknown,
}

/// Asks the platform how the phone is connected (no Google services needed).
/// Tests override it.
final networkKindProvider = Provider<Future<NetworkKind> Function()>(
  (ref) => () async {
    try {
      final found = await Connectivity().checkConnectivity();
      if (found.contains(ConnectivityResult.wifi) ||
          found.contains(ConnectivityResult.ethernet)) {
        return NetworkKind.wifi;
      }
      if (found.contains(ConnectivityResult.mobile)) return NetworkKind.mobile;
      if (found.every((r) => r == ConnectivityResult.none)) {
        return NetworkKind.offline;
      }
      return NetworkKind.unknown;
    } on Object {
      return NetworkKind.unknown;
    }
  },
);
