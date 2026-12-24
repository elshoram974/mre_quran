import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/data/prayer_alarm_platform.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('net.mrecode.mre_quran/prayer_alarm');
  const platform = ChannelPrayerAlarmPlatform();
  final calls = <MethodCall>[];

  void answer(Object? Function(MethodCall) reply) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return reply(call);
          });

  setUp(calls.clear);
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  test('the dismissed rings are read by key and moment, and one is set again '
      'by its key', () async {
    final at = DateTime(2026, 10, 9, 4, 50);
    answer(
      (call) =>
          call.method == 'skipped' ? {'k': at.millisecondsSinceEpoch} : null,
    );
    expect(await platform.skipped(), {'k': at});
    await platform.unskip('k');
    expect(calls.map((call) => call.method), ['skipped', 'unskip']);
    expect(calls.last.arguments, 'k');
  });

  test('a plan is taken whole, in part, or not at all', () async {
    const config = PrayerAlarmConfig(
      stopLabel: 'Stop',
      snoozeLabel: 'Snooze',
      channelName: 'Alarms',
      payload: 'p',
      rtl: false,
    );
    Future<AlarmHandover> take() => platform.schedule(const [], config);
    answer((_) => null);
    expect(await take(), AlarmHandover.complete);
    answer((_) => 'partial');
    expect(await take(), AlarmHandover.partial);
    answer((_) => throw PlatformException(code: 'unavailable'));
    expect(await take(), AlarmHandover.refused);
  });

  test('a phone without the call has dismissed none', () async {
    expect(await platform.skipped(), isEmpty);
    await platform.unskip('k');
  });
}
