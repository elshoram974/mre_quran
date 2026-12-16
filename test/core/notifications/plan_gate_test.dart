import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/notifications/plan_gate.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late DateTime clock;
  late String phone;
  late bool dropped;
  late int plans;
  late bool done;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    clock = DateTime(2026, 12, 16, 10);
    phone = 'Cairo';
    dropped = false;
    plans = 0;
    done = true;
  });

  // A new one each time the app starts; what it kept stays.
  SavedPlanGate start() => SavedPlanGate(
    surroundings: () async => phone,
    dropped: () async => dropped,
    now: () => clock,
  );

  /// Opens the app and asks for the plan, as its start does; returns how many
  /// were made.
  Future<int> open({String inputs = 'a', SavedPlanGate? gate}) async {
    final before = plans;
    await (gate ?? start()).run(
      'prayers',
      ifChanged: true,
      inputs: () async => [inputs],
      plan: () async {
        plans++;
        return done;
      },
    );
    return plans - before;
  }

  test('plans once, and not again at the next openings of the day', () async {
    expect(await open(), 1);
    clock = clock.add(const Duration(hours: 9));
    expect(await open(), 0);
    expect(await open(), 0);
  });

  test('plans again when something it is made from changes', () async {
    await open();
    expect(await open(inputs: 'b'), 1, reason: 'a choice, or the place');
    phone = 'London';
    expect(await open(inputs: 'b'), 1, reason: 'the zone or a permission');
    clock = DateTime(2026, 12, 17, 0, 5);
    expect(await open(inputs: 'b'), 1, reason: 'a new day');
    expect(await open(inputs: 'b'), 0);
  });

  test('plans again after the clock was set back, the app closed', () async {
    await open();
    clock = DateTime(2026, 12, 16, 8);
    expect(await open(), 1);
    expect(await open(), 0);
  });

  test('plans again after the clock was set forward and back', () async {
    await open();
    clock = DateTime(2026, 12, 16, 18);
    expect(await open(), 0, reason: 'what is ahead still holds');
    clock = DateTime(2026, 12, 16, 10, 30);
    expect(await open(), 1);
  });

  test('takes a small step back for the network, not a change', () async {
    await open();
    clock = clock.subtract(const Duration(seconds: 40));
    expect(await open(), 0);
  });

  test('plans again when the system dropped the alarms', () async {
    await open();
    dropped = true;
    expect(await open(), 1);
    dropped = false;
    expect(await open(), 0);
  });

  test('a plan that was not done is made again', () async {
    done = false;
    await open();
    done = true;
    expect(await open(), 1);
    expect(await open(), 0);
  });

  test('a plan asked for outright is made, and noted', () async {
    final gate = start();
    await open(gate: gate);
    await gate.run(
      'prayers',
      inputs: () async => ['a'],
      plan: () async {
        plans++;
        return true;
      },
    );
    expect(plans, 2);
    expect(await open(), 0);
  });

  test('forgetting one, or all, plans it again', () async {
    final gate = start();
    await open(gate: gate);
    await gate.forget('prayers');
    expect(await open(gate: gate), 1);
    await gate.forgetAll();
    expect(await open(gate: gate), 1);
  });

  test('plans when the phone cannot be read', () async {
    await open();
    final gate = SavedPlanGate(
      surroundings: () async => throw StateError('unreadable'),
      now: () => clock,
    );
    expect(await open(gate: gate), 1);
    expect(await open(), 1, reason: 'what it holds is unknown since');
  });
}
