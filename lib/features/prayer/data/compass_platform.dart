import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// A reading on the device's own axes: x toward its right edge, y toward its
/// top edge, z out of its screen, as Android and `sensors_plus` report them.
typedef DeviceAxes = ({double x, double y, double z});

/// Where iOS sends the calibrated magnetic field (`ios/Runner/AppDelegate.swift`).
const _compassField = EventChannel('net.mrecode.mre_quran/compass_field');

/// Where iOS and Android send how the screen is turned on the device
/// (`ios/Runner/AppDelegate.swift`, `ScreenTurns.kt`).
const _screenTurns = EventChannel('net.mrecode.mre_quran/screen_turns');

/// The accelerometer while it is listened to, in m/s². At rest it reads
/// straight up: a device lying flat with its screen up reads (0, 0, +g), on
/// iOS too (`sensors_plus` turns iOS's readings round to Android's).
Stream<DeviceAxes> gravityReadings() =>
    accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval)
        .map((event) => (x: event.x, y: event.y, z: event.z));

/// The Earth's magnetic field while it is listened to, in µT on the device's
/// axes. An error when the device has no usable magnetometer.
///
/// On Android it is the magnetometer through `sensors_plus`, which the system
/// already corrects for the device's own magnetism. On iOS `sensors_plus`
/// gives the raw magnetometer, which still holds that magnetism (enough to
/// turn the heading tens of degrees), so iOS sends Core Motion's calibrated
/// field instead: the same units and axes, nothing until it is calibrated,
/// and from magnetic north, never true north (the app adds the declination).
Stream<DeviceAxes> magneticFieldReadings() {
  if (defaultTargetPlatform != TargetPlatform.iOS) {
    return magnetometerEventStream(samplingPeriod: SensorInterval.uiInterval)
        .map((event) => (x: event.x, y: event.y, z: event.z));
  }
  return _compassField.receiveBroadcastStream().map((event) {
    final values = event as List<Object?>;
    return (
      x: (values[0]! as num).toDouble(),
      y: (values[1]! as num).toDouble(),
      z: (values[2]! as num).toDouble(),
    );
  });
}

/// How the screen is turned on the device while it is listened to, in
/// quarter turns clockwise from the device's top edge to the top of the
/// screen as drawn (0 to 3): the current turn first, then each change.
///
/// iOS counts portrait 0, landscape right 1, upside down 2, landscape left 3;
/// Android sends `Display.getRotation()`, whose `ROTATION_90` is the same
/// turn as iOS's landscape right. Flutter does not say which way a sideways
/// screen is turned, nor that one is upside down.
Stream<int> screenQuarterTurns() =>
    _screenTurns.receiveBroadcastStream().map((event) => (event! as int) % 4);
