import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../domain/phone_maker.dart';

/// The few things about the phone the permission guides and warnings need.
abstract interface class PhonePlatform {
  /// Whose settings the phone has.
  Future<PhoneMaker> maker();

  /// Whether the alarm volume is at zero, so a ringing alarm is silent. False
  /// where it cannot be read (iOS keeps no alarm volume of its own).
  Future<bool> alarmVolumeIsZero();

  /// Opens the phone's sound settings (Android).
  Future<void> openSoundSettings();
}

/// [PhonePlatform] over the app's own channel
/// (`android/app/src/main/kotlin/net/mrecode/mre_quran/PhoneChannel.kt`).
class ChannelPhonePlatform implements PhonePlatform {
  /// Creates the platform.
  const ChannelPhonePlatform();

  static const _channel = MethodChannel('net.mrecode.mre_quran/phone');

  bool get _android => defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<PhoneMaker> maker() async {
    if (!_android) return PhoneMaker.apple;
    try {
      final answer = await _channel.invokeMapMethod<String, String>('maker');
      return PhoneMaker.ofAndroid(
        manufacturer: answer?['manufacturer'] ?? '',
        brand: answer?['brand'] ?? '',
      );
    } on Object catch (error) {
      AppLogger.debug('Phone maker unknown: ${error.runtimeType}');
      return PhoneMaker.otherAndroid;
    }
  }

  @override
  Future<bool> alarmVolumeIsZero() async {
    if (!_android) return false;
    try {
      return await _channel.invokeMethod<int>('alarmVolume') == 0;
    } on Object catch (error) {
      AppLogger.debug('Alarm volume unread: ${error.runtimeType}');
      return false;
    }
  }

  @override
  Future<void> openSoundSettings() async {
    if (!_android) return;
    try {
      await _channel.invokeMethod<bool>('openSoundSettings');
    } on Object catch (error) {
      AppLogger.debug('Sound settings did not open: ${error.runtimeType}');
    }
  }
}
