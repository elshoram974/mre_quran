import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/adhan/data/adhan_platform.dart';

const _channel = MethodChannel('net.mrecode.mre_quran/adhan');

const _config = AdhanAlertConfig(
  voicePath: null,
  stopWhenFlipped: true,
  stopLabel: 'Stop',
  channelName: 'Adhan',
  payload: 'prayer:times',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(_channel, null));

  final alarms = [
    AdhanAlarm(id: 1, at: DateTime(2026, 10, 8, 12), title: 't', body: 'b'),
  ];

  test('schedule says the platform took the alarms', () async {
    MethodCall? received;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      received = call;
      return null;
    });
    expect(await ChannelAdhanPlatform().schedule(alarms, _config), isTrue);
    expect(received?.method, 'schedule');
  });

  test(
    'schedule says when the platform failed, instead of hiding it',
    () async {
      messenger.setMockMethodCallHandler(
        _channel,
        (call) async => throw PlatformException(code: 'boom'),
      );
      expect(await ChannelAdhanPlatform().schedule(alarms, _config), isFalse);
    },
  );

  test('schedule says so where there is no adhan player at all', () async {
    expect(await ChannelAdhanPlatform().schedule(alarms, _config), isFalse);
  });
}
