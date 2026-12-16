import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../diagnostics/app_logger.dart';
import 'planned_reminder_scheduler.dart';
import 'reminder_scheduler.dart';

/// Where the planners ask whether there is anything to plan, so the app
/// starting or coming back works out and hands over only what changed. `main`
/// and the background re-plan override it; the default plans every time, which
/// keeps tests off the platform.
final planGateProvider = Provider<PlanGate>((ref) => const PlanGate());

/// Plans every time; [SavedPlanGate] skips what still holds.
class PlanGate {
  /// Creates the gate.
  const PlanGate();

  /// Runs [plan], which says whether it was done, for [key]. With
  /// [ifChanged], it is not run when the phone already holds what [inputs]
  /// (anything JSON takes) would give it.
  Future<void> run(
    String key, {
    required Future<Object?> Function() inputs,
    required Future<bool> Function() plan,
    bool ifChanged = false,
  }) async {
    await plan();
  }

  /// Forgets what [key] was planned from.
  Future<void> forget(String key) async {}

  /// Forgets every plan: each is made afresh when next asked for.
  Future<void> forgetAll() async {}

  /// Has the phone read again (its zone, permissions) at the next question.
  void refresh() {}
}

/// [PlanGate] kept in the app's preferences.
///
/// A plan holds while it was made today, from the same inputs, on a phone
/// whose surroundings (time zone, offset from UTC, permissions, app version)
/// are as they were. Every plan is forgotten when the clock was set back since
/// the app last looked, or the system dropped the app's alarms.
class SavedPlanGate extends PlanGate {
  /// Creates the gate. [surroundings] says what every plan hangs on besides
  /// its inputs; [dropped], asked once, whether the alarms were taken away.
  SavedPlanGate({
    required this.surroundings,
    this.dropped,
    SharedPreferencesAsync? preferences,
    this.now = DateTime.now,
  }) : _preferences = preferences ?? SharedPreferencesAsync();

  /// The gate of this phone, over the planner of its notifications.
  factory SavedPlanGate.forDevice(PlannedReminderScheduler scheduler) =>
      SavedPlanGate(
        surroundings: () async {
          String? zone;
          try {
            zone = await readDeviceTimeZone();
          } on Object catch (error) {
            AppLogger.debug('Time zone unreadable: ${error.runtimeType}');
          }
          final app = await PackageInfo.fromPlatform();
          return jsonEncode([
            zone,
            DateTime.now().timeZoneOffset.inMinutes,
            await scheduler.isAllowed(),
            await scheduler.canScheduleExact(),
            app.version,
            app.buildNumber,
          ]);
        },
        dropped: () async {
          // iOS keeps its notifications through a force quit and a restart.
          if (defaultTargetPlatform != TargetPlatform.android) return false;
          final gone =
              await const MethodChannel('net.mrecode.mre_quran/plan')
                  .invokeMethod<bool>('dropped') ??
              false;
          if (gone) await scheduler.restore();
          return gone;
        },
      );

  /// Reads what every plan hangs on besides its own inputs.
  final Future<String> Function() surroundings;

  /// Whether the system took the app's alarms away since this was last asked.
  final Future<bool> Function()? dropped;

  /// The current time.
  final DateTime Function() now;

  final SharedPreferencesAsync _preferences;

  /// How far the clock may step back on its own, as the network corrects it.
  static const Duration drift = Duration(minutes: 1);

  static const String _prefix = 'plan.';
  static const String _seen = 'plan.seen';

  Future<void> _turn = Future.value();
  Future<String>? _around;
  bool _askedDropped = false;

  @override
  void refresh() => _around = null;

  @override
  Future<void> run(
    String key, {
    required Future<Object?> Function() inputs,
    required Future<bool> Function() plan,
    bool ifChanged = false,
  }) async {
    String? signature;
    try {
      await _exclusive(_look);
      final day = now();
      signature = jsonEncode([
        '${day.year}-${day.month}-${day.day}',
        await (_around ??= surroundings()),
        await inputs(),
      ]);
      if (ifChanged &&
          await _preferences.getString('$_prefix$key') == signature) {
        return;
      }
    } on Object catch (error) {
      // What cannot be told is planned.
      AppLogger.debug('Plan unchecked: ${error.runtimeType}');
      _around = null;
    }
    // Forgotten first: a plan that fails half-way holds nothing.
    await forget(key);
    if (await plan() && signature != null) {
      try {
        await _preferences.setString('$_prefix$key', signature);
      } on Object catch (error) {
        AppLogger.debug('Plan not noted: ${error.runtimeType}');
      }
    }
  }

  @override
  Future<void> forget(String key) async {
    try {
      await _preferences.remove('$_prefix$key');
    } on Object catch (error) {
      AppLogger.debug('Plan not forgotten: ${error.runtimeType}');
    }
  }

  @override
  Future<void> forgetAll() {
    refresh();
    return _exclusive(_clear);
  }

  Future<void> _clear() async {
    try {
      for (final key in await _preferences.getKeys()) {
        if (key.startsWith(_prefix) && key != _seen) {
          await _preferences.remove(key);
        }
      }
    } on Object catch (error) {
      AppLogger.debug('Plans not forgotten: ${error.runtimeType}');
    }
  }

  /// Whether something outside the inputs undid the plans: the alarms taken
  /// away, or the clock set back.
  Future<void> _look() async {
    if (!_askedDropped) {
      _askedDropped = true;
      if (await dropped?.call() ?? false) await _clear();
    }
    final at = now().millisecondsSinceEpoch;
    final seen = await _preferences.getInt(_seen);
    if (seen != null && at < seen - drift.inMilliseconds) {
      await _clear();
    } else if (seen != null && at - seen < drift.inMilliseconds) {
      return;
    }
    await _preferences.setInt(_seen, at);
  }

  /// Runs [action] after the ones before it, so no question is answered while
  /// the plans are being forgotten.
  Future<void> _exclusive(Future<void> Function() action) {
    final result = _turn.then((_) => action());
    _turn = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}
