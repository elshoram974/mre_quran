import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/data/compass_platform.dart';

/// The channels as the native code names them (ios/Runner/AppDelegate.swift,
/// android/.../ScreenTurns.kt).
const _field = EventChannel('net.mrecode.mre_quran/compass_field');
const _turns = EventChannel('net.mrecode.mre_quran/screen_turns');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// Answers a listen on [channel] by sending [events] (a [PlatformException]
  /// as an error), and counts the cancels.
  List<int> serve(EventChannel channel, List<Object?> events) {
    final cancels = <int>[];
    messenger.setMockStreamHandler(
      channel,
      MockStreamHandler.inline(
        onListen: (_, sink) {
          for (final event in events) {
            if (event is PlatformException) {
              sink.error(code: event.code, message: event.message);
            } else {
              sink.success(event);
            }
          }
        },
        onCancel: (_) => cancels.add(1),
      ),
    );
    addTearDown(() => messenger.setMockStreamHandler(channel, null));
    return cancels;
  }

  group('the magnetic field on iOS', () {
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test(
      'comes from Core Motion\'s calibrated field, x, y and z in µT',
      () async {
        serve(_field, [
          [12.5, -3.25, -40.0],
          // The standard codec may send a whole number as an int.
          [0, 25, -40],
        ]);
        final readings = await magneticFieldReadings().take(2).toList();
        expect(readings, [
          (x: 12.5, y: -3.25, z: -40.0),
          (x: 0.0, y: 25.0, z: -40.0),
        ]);
      },
    );

    test('a device with no calibrated magnetometer sends an error down the '
        'stream, where the compass can show it', () async {
      serve(_field, [
        PlatformException(
          code: 'UNAVAILABLE',
          message: 'No calibrated magnetometer',
        ),
      ]);
      await expectLater(
        magneticFieldReadings(),
        emitsError(
          isA<PlatformException>().having(
            (error) => error.code,
            'code',
            'UNAVAILABLE',
          ),
        ),
      );
    });

    test('stops Core Motion when the compass stops listening', () async {
      final cancels = serve(_field, [
        [1.0, 2.0, 3.0],
      ]);
      await magneticFieldReadings().first;
      await pumpEventQueue();
      expect(cancels, [1]);
    });
  });

  group('the screen\'s turn on the device', () {
    test('is a whole number of quarter turns, 0 to 3', () async {
      serve(_turns, [0, 1, 2, 3, 4]);
      expect(await screenQuarterTurns().take(5).toList(), [0, 1, 2, 3, 0]);
    });

    test('an error reaches the compass', () async {
      serve(_turns, [
        PlatformException(code: 'UNAVAILABLE', message: 'No window scene'),
      ]);
      await expectLater(
        screenQuarterTurns(),
        emitsError(isA<PlatformException>()),
      );
    });
  });
}
