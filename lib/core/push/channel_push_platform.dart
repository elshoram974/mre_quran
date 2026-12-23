import 'dart:async';

import 'package:flutter/services.dart';

import '../diagnostics/app_logger.dart';
import 'push_platform.dart';

/// Android's push, in the app's own Kotlin (`PushChannel.kt`), which picks
/// Google's service or Huawei's.
class ChannelPushPlatform implements PushPlatform {
  /// Creates one. [limit] is how long a call that needs the network may take.
  const ChannelPushPlatform({this.limit = const Duration(seconds: 15)});

  /// The channel `PushChannel.kt` answers on.
  static const MethodChannel channel = MethodChannel(
    'net.mrecode.mre_quran/push',
  );

  /// A call with no network may never be answered.
  final Duration limit;

  @override
  Future<bool> available() async => await _ask<bool>('available') ?? false;

  @override
  Future<void> configure({
    required String language,
    required String channelName,
    required bool enabled,
  }) => _ask<void>('configure', {
    'language': language,
    'channelName': channelName,
    'enabled': enabled,
  });

  @override
  Future<bool> subscribe(String topic) async =>
      await _ask<bool>('subscribe', topic) ?? false;

  @override
  Future<bool> unsubscribe(String topic) async =>
      await _ask<bool>('unsubscribe', topic) ?? false;

  @override
  Future<String?> token() => _ask<String>('token');

  @override
  Future<bool> stop() async => await _ask<bool>('stop') ?? false;

  @override
  Stream<String> get taps => const Stream<String>.empty();

  @override
  Future<String?> takeTap() async => null;

  Future<T?> _ask<T>(String method, [Object? arguments]) async {
    try {
      return await channel.invokeMethod<T>(method, arguments).timeout(limit);
    } on Object catch (error) {
      AppLogger.debug('Push $method failed: ${error.runtimeType}');
      return null;
    }
  }
}
