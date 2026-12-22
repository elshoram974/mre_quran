import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/time/day_key.dart';
import '../../../core/time/ticking_clock.dart';
import '../data/tasbih_repository.dart';
import '../domain/tasbih_state.dart';
import '../domain/tasbih_subject.dart';

/// Keeps the tasbih on the device. Tests override it.
final tasbihRepositoryProvider = Provider<TasbihRepository>(
  (ref) => LocalTasbihRepository(SharedPreferencesAsync()),
);

/// The calendar day on the phone's clock, as the tasbih counts it. Read when
/// asked, so a day that turns or a clock that is moved is seen at the next tap.
final tasbihDayProvider = Provider<String Function()>(
  (ref) =>
      () => dayKey(ref.read(clockProvider)()),
);

/// Plays the click of one count. The platform's own click: no sound file is
/// carried for it, and a phone that has its touch sounds off stays quiet.
/// Tests override it.
final tasbihClickProvider = Provider<void Function()>(
  (ref) =>
      () => unawaited(SystemSound.play(SystemSoundType.click)),
);

/// The tasbih: a tap shows at once and is saved in the background.
final tasbihProvider = AsyncNotifierProvider<TasbihNotifier, TasbihState>(
  TasbihNotifier.new,
);

/// Owns [tasbihProvider].
class TasbihNotifier extends AsyncNotifier<TasbihState> {
  TasbihRepository get _repository => ref.read(tasbihRepositoryProvider);

  String get _day => ref.read(tasbihDayProvider)();

  bool _saving = false;
  bool _again = false;

  @override
  Future<TasbihState> build() => _repository.load();

  /// Counts one. Null until the saved state has been read, so a tap that comes
  /// too early is not lost under it.
  TasbihTapResult? tap() {
    final before = state.value;
    if (before == null) return null;
    final day = _day;
    final after = before.tap(day);
    if (identical(after, before)) return const TasbihTapResult();
    _set(after);
    return before.resultOf(after, day);
  }

  /// Takes back the last tap.
  void undo() => _change((s) => s.undo());

  /// Starts the dhikr being counted again from zero.
  void reset() => _change((s) => s.reset());

  /// Counts [subject] from now on.
  void choose(TasbihSubject subject) => _change((s) => s.choose(subject));

  /// Sets the lap.
  void setTarget(TasbihTarget target) => _change((s) => s.withTarget(target));

  /// Sets the daily goal; 0 for none.
  void setGoal(int goal) => _change((s) => s.withGoal(goal));

  /// Keeps the screen on while the tasbih is open, or not.
  void setKeepAwake(bool value) => _change((s) => s.withKeepAwake(value));

  /// Makes the soft click for each count, or not.
  void setSound(bool value) => _change((s) => s.withSound(value));

  void _change(TasbihState Function(TasbihState) change) {
    final before = state.value;
    if (before != null) _set(change(before));
  }

  void _set(TasbihState next) {
    state = AsyncData(next);
    unawaited(_save());
  }

  /// Writes the latest state; taps that come while a write is going are
  /// folded into one more write after it, so a fast counter never queues a
  /// write per tap.
  Future<void> _save() async {
    if (_saving) {
      _again = true;
      return;
    }
    _saving = true;
    try {
      do {
        _again = false;
        if (!ref.mounted) return;
        final latest = state.value;
        if (latest != null) await _repository.save(latest);
      } while (_again && ref.mounted);
    } finally {
      _saving = false;
    }
  }
}
