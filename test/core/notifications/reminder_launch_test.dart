import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler.dart';

const MethodChannel _channel = MethodChannel(
  'dexterous.com/flutter/local_notifications',
);

const Map<String, Object?> _tap = {
  'notificationId': 1,
  'payload': 'adhkar:morning',
  'notificationResponseType': 0,
};

/// A tap reaching Dart from the phone, as on a screen already there.
Future<void> _arrives() => TestDefaultBinaryMessengerBinding
    .instance
    .defaultBinaryMessenger
    .handlePlatformMessage(
      _channel.name,
      _channel.codec.encodeMethodCall(
        const MethodCall('didReceiveNotificationResponse', _tap),
      ),
      (_) {},
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Starts the scheduler on a phone that says the app was opened by the tap
  /// when [launched], and sends it that tap as well when [tapped].
  Future<(String?, List<String>)> start({
    required bool launched,
    required bool tapped,
  }) async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      if (call.method == 'initialize') return true;
      if (call.method == 'getNotificationAppLaunchDetails') {
        if (tapped) await _arrives();
        return {
          'notificationLaunchedApp': launched,
          if (launched) 'notificationResponse': _tap,
        };
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
    final scheduler = await LocalReminderScheduler.create();
    final taps = <String>[];
    final listening = scheduler.taps.listen(taps.add);
    addTearDown(listening.cancel);
    await pumpEventQueue();
    return (scheduler.launchPayload, taps);
  }

  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('a tap that opened the app is said once', () async {
    final (launch, taps) = await start(launched: true, tapped: false);
    expect(launch, 'adhkar:morning');
    expect(taps, isEmpty);
  });

  test('a tap told both ways, on a rebuilt screen, is said once', () async {
    final (launch, taps) = await start(launched: true, tapped: true);
    expect(launch, 'adhkar:morning');
    expect(taps, isEmpty);
  });

  test('a tap that did not open the app comes to the listeners', () async {
    final (launch, taps) = await start(launched: false, tapped: true);
    expect(launch, isNull);
    expect(taps, ['adhkar:morning']);
  });
}
