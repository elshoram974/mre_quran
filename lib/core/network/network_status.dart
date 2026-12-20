import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';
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

/// Whether what is at an address can be had now. A phone can be on Wi-Fi with
/// no internet behind it (a quota used up, a router cut off), which
/// [networkKindProvider] does not see. Tests override it.
final serverAnswersProvider = Provider<Future<bool> Function(Uri)>(
  (ref) => _serverAnswers,
);

/// The longest an answer is waited for.
const Duration _answerWait = Duration(seconds: 5);

const MethodChannel _networkChannel = MethodChannel(
  'net.mrecode.mre_quran/network',
);

/// Android judges it itself, at once, and holds downloads by that judgement
/// (`NetworkState.kt`); elsewhere the server is asked, and any answer will do.
Future<bool> _serverAnswers(Uri uri) async {
  if (Platform.isAndroid) {
    try {
      if (await _networkChannel.invokeMethod<bool>('works') case final works?) {
        return works;
      }
    } on Object {
      // No activity to ask: the server is asked instead.
    }
  }
  final client = HttpClient()..connectionTimeout = _answerWait;
  try {
    final request = await client.headUrl(uri).timeout(_answerWait);
    request.followRedirects = false;
    await request.close().timeout(_answerWait);
    return true;
  } on Object {
    return false;
  } finally {
    client.close(force: true);
  }
}
