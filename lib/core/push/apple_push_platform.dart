import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';

import '../diagnostics/app_logger.dart';
import 'channel_push_platform.dart';
import 'push_platform.dart';

/// Apple's push: APNs through Firebase Cloud Messaging. The system shows the
/// notice; `AppDelegate.swift` hands a tap's route over the app's channel.
class ApplePushPlatform implements PushPlatform {
  /// Creates one.
  ApplePushPlatform();

  static const Duration _limit = Duration(seconds: 15);

  /// How often, and for how long, APNs is waited for after registering.
  static const Duration _apnsStep = Duration(seconds: 1);
  static const int _apnsSteps = 5;

  @override
  Future<bool> available() async => Firebase.apps.isNotEmpty;

  /// The sender writes the alert's words itself.
  @override
  Future<void> configure({
    required String language,
    required String channelName,
    required bool enabled,
  }) async {}

  @override
  Future<bool> subscribe(String topic) => _done('subscribe', () async {
    final messaging = FirebaseMessaging.instance;
    // Registers with APNs; Info.plist keeps this off until then.
    await messaging.setAutoInitEnabled(true);
    if (!await _hasApnsToken()) return false;
    await messaging.subscribeToTopic(topic);
    return true;
  });

  @override
  Future<bool> unsubscribe(String topic) => _done('unsubscribe', () async {
    if (!await _hasApnsToken()) return false;
    await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
    return true;
  });

  @override
  Future<String?> token() async {
    try {
      final messaging = FirebaseMessaging.instance;
      if (await messaging.getAPNSToken() == null) return null;
      return await messaging.getToken().timeout(_limit);
    } on Object catch (error) {
      AppLogger.debug('Push token failed: ${error.runtimeType}');
      return null;
    }
  }

  @override
  Future<bool> stop() => _done('stop', () async {
    await FirebaseMessaging.instance.setAutoInitEnabled(false);
    await FirebaseMessaging.instance.deleteToken();
    return true;
  });

  @override
  Stream<String> get taps {
    late final StreamController<String> controller;
    controller = StreamController<String>(
      onListen: () =>
          ChannelPushPlatform.channel.setMethodCallHandler((call) async {
            if (call.method == 'tapped' && call.arguments is String) {
              controller.add(call.arguments as String);
            }
          }),
      onCancel: () => ChannelPushPlatform.channel.setMethodCallHandler(null),
    );
    return controller.stream;
  }

  @override
  Future<String?> takeTap() async {
    try {
      return await ChannelPushPlatform.channel.invokeMethod<String>('takeTap');
    } on PlatformException catch (error) {
      AppLogger.debug('Push tap not read: ${error.code}');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<bool> _hasApnsToken() async {
    for (var step = 0; step < _apnsSteps; step++) {
      if (await FirebaseMessaging.instance.getAPNSToken() != null) return true;
      await Future<void>.delayed(_apnsStep);
    }
    return false;
  }

  Future<bool> _done(String what, Future<bool> Function() task) async {
    try {
      return await task().timeout(_limit);
    } on Object catch (error) {
      AppLogger.debug('Push $what failed: ${error.runtimeType}');
      return false;
    }
  }
}
