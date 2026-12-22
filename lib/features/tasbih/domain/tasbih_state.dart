import 'package:meta/meta.dart';

import '../../../core/time/day_key.dart';
import 'tasbih_subject.dart';

/// One tap, kept so that it can be taken back: what it was counted for and on
/// which day.
@immutable
class TasbihTap {
  /// Creates the record of a tap on [day] for the dhikr [key].
  const TasbihTap(this.key, this.day);

  /// The count the tap went to ([TasbihSubject.key]).
  final String key;

  /// The calendar day it was made.
  final String day;
}

/// What a tap did beyond adding one.
@immutable
class TasbihTapResult {
  /// Creates the result.
  const TasbihTapResult({this.lapDone = false, this.goalReached = false});

  /// Whether the count reached the target (a lap is done).
  final bool lapDone;

  /// Whether the day's total reached the daily goal with this tap.
  final bool goalReached;
}

/// The whole of the tasbih: what is counted, the counts of each dhikr, the
/// day totals the statistics are made of, and the choices. All of it is kept
/// on the device and nowhere else.
///
/// Immutable: every change gives a new state, so the page only renders it.
@immutable
class TasbihState {
  /// Creates a state; the default is a first use.
  const TasbihState({
    this.subject = TasbihSubject.free,
    this.target = TasbihTarget.thirtyThree,
    this.counts = const {},
    this.texts = const {},
    this.days = const {},
    this.goal = 0,
    this.keepAwake = false,
    this.sound = false,
    this.undoable = const [],
  });

  /// Reads the saved form; anything unreadable is left out, so a damaged save
  /// never stops the tasbih.
  factory TasbihState.fromJson(Object? json) {
    if (json is! Map<String, Object?>) return const TasbihState();
    final counts = <String, int>{};
    final texts = <String, String>{};
    final saved = json['counts'];
    if (saved is Map<String, Object?>) {
      for (final MapEntry(:key, :value) in saved.entries) {
        if (value is! Map<String, Object?>) continue;
        final count = value['count'];
        final text = value['text'];
        if (count is! int || count < 0 || count > maxCount) continue;
        if (TasbihSubject.restore(key, text is String ? text : '') == null) {
          continue;
        }
        counts[key] = count;
        texts[key] = text is String ? text : '';
      }
    }
    final days = <String, int>{};
    final savedDays = json['days'];
    if (savedDays is Map<String, Object?>) {
      for (final MapEntry(:key, :value) in savedDays.entries) {
        if (isDayKey(key) && value is int && value > 0) days[key] = value;
      }
    }
    final current = json['subject'];
    final subject = current is Map<String, Object?>
        ? TasbihSubject.restore(
            '${current['key']}',
            current['text'] is String ? current['text']! as String : '',
          )
        : null;
    final goal = json['goal'];
    return TasbihState(
      subject: subject ?? TasbihSubject.free,
      target: TasbihTarget.byName(json['target']),
      counts: counts,
      texts: texts,
      days: _pruned(days),
      goal: goal is int && goal >= 0 && goal <= maxGoal ? goal : 0,
      keepAwake: json['keep_awake'] == true,
      sound: json['sound'] == true,
    );
  }

  /// The most one count can reach.
  static const int maxCount = 99999999;

  /// The largest daily goal.
  static const int maxGoal = 100000;

  /// How many days of totals are kept.
  static const int daysKept = 400;

  /// How many taps can be taken back one by one.
  static const int undoDepth = 100;

  /// What is being counted.
  final TasbihSubject subject;

  /// The count that makes a lap.
  final TasbihTarget target;

  /// The count of each dhikr ever counted, by [TasbihSubject.key].
  final Map<String, int> counts;

  /// The words of each key in [counts], for listing them.
  final Map<String, String> texts;

  /// What was counted on each calendar day, over every dhikr.
  final Map<String, int> days;

  /// The daily goal, 0 for none.
  final int goal;

  /// Whether the screen is kept on while the tasbih is open.
  final bool keepAwake;

  /// Whether each count makes a soft click.
  final bool sound;

  /// The taps that can still be taken back, the last at the end. Not kept: a
  /// new run of the app starts with none.
  final List<TasbihTap> undoable;

  /// The saved form.
  Map<String, Object?> toJson() => {
    'subject': {'key': subject.key, 'text': subject.text},
    'target': target.name,
    'counts': {
      for (final MapEntry(:key, :value) in counts.entries)
        key: {'count': value, 'text': texts[key] ?? ''},
    },
    'days': days,
    'goal': goal,
    'keep_awake': keepAwake,
    'sound': sound,
  };

  /// The count of the dhikr being counted.
  int get count => counts[subject.key] ?? 0;

  /// The count of a lap, or null with no target.
  int? get lap => target.size;

  /// How many laps are done.
  int get laps => lap == null ? 0 : count ~/ lap!;

  /// Where the count stands in its lap: it reaches the lap's size and the next
  /// tap starts again at one. Without a target, the count itself.
  int get inLap {
    final size = lap;
    if (size == null || count == 0) return count;
    return (count - 1) % size + 1;
  }

  /// Whether the count stands exactly on the end of a lap.
  bool get atTarget => lap != null && count > 0 && count % lap! == 0;

  /// How much of the lap is done, from 0 to 1; 0 with no target.
  double get progress {
    final size = lap;
    return size == null ? 0 : inLap / size;
  }

  /// Whether a tap can be taken back.
  bool get canUndo => undoable.isNotEmpty;

  /// What was counted on [day].
  int today(String day) => days[day] ?? 0;

  /// The words of the dhikr counted under [key]; empty for the free count.
  String textOf(String key) => key == TasbihSubject.free.key
      ? ''
      : (texts[key] ?? (key == subject.key ? subject.text : ''));

  /// The dhikr with a count, the biggest first, as `(key, text, count)`; the
  /// free count is among them.
  List<({String key, String text, int count})> get counted =>
      [
        for (final MapEntry(:key, value: count) in counts.entries)
          if (count > 0) (key: key, text: textOf(key), count: count),
      ]..sort((a, b) {
        final byCount = b.count.compareTo(a.count);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });

  /// One more on the dhikr being counted, on [day].
  TasbihState tap(String day) {
    if (count >= maxCount) return this;
    final key = subject.key;
    final next = {...days, day: today(day) + 1};
    final trail = [...undoable, TasbihTap(key, day)];
    return _copy(
      counts: {...counts, key: count + 1},
      texts: {...texts, key: subject.text},
      days: next.length > daysKept + 20 ? _pruned(next) : next,
      undoable: trail.length > undoDepth
          ? trail.sublist(trail.length - undoDepth)
          : trail,
    );
  }

  /// The result of [tap] on [day] over this state: [next] is the state after.
  TasbihTapResult resultOf(TasbihState next, String day) => TasbihTapResult(
    lapDone: next.atTarget && next.count > count,
    goalReached: goal > 0 && today(day) < goal && next.today(day) >= goal,
  );

  /// The last tap taken back: its count and its day's total go down by one.
  TasbihState undo() {
    if (undoable.isEmpty) return this;
    final tap = undoable.last;
    final left = counts[tap.key] ?? 0;
    final day = days[tap.day] ?? 0;
    return _copy(
      counts: {...counts, tap.key: left > 0 ? left - 1 : 0},
      days: {
        for (final MapEntry(:key, :value) in days.entries)
          if (key != tap.day) key: value else if (day > 1) key: day - 1,
      },
      undoable: undoable.sublist(0, undoable.length - 1),
    );
  }

  /// The count of the dhikr being counted back to zero. The day totals stay:
  /// what was said was said. Its taps can no longer be taken back.
  TasbihState reset() => _copy(
    counts: {...counts, subject.key: 0},
    undoable: [
      for (final tap in undoable)
        if (tap.key != subject.key) tap,
    ],
  );

  /// [next] counted from now on; its own count is where it was left.
  TasbihState choose(TasbihSubject next) => _copy(
    subject: next,
    texts: next.isFree ? texts : {...texts, next.key: next.text},
  );

  /// The lap set to [value].
  TasbihState withTarget(TasbihTarget value) => _copy(target: value);

  /// The daily goal set to [value], held between 0 and [maxGoal].
  TasbihState withGoal(int value) => _copy(goal: value.clamp(0, maxGoal));

  /// The screen kept on, or not.
  TasbihState withKeepAwake(bool value) => _copy(keepAwake: value);

  /// The click of each count on, or off.
  TasbihState withSound(bool value) => _copy(sound: value);

  /// How many days in a row, ending [today] (or yesterday while nothing is
  /// counted yet today), have a count. Days are counted on the calendar.
  int streak(String today) {
    var day = (days[today] ?? 0) > 0 ? today : dayBefore(today);
    var run = 0;
    while ((days[day] ?? 0) > 0) {
      run++;
      day = dayBefore(day);
    }
    return run;
  }

  /// The last [length] days up to [today], oldest first, with what was
  /// counted on each.
  List<({String day, int count})> lastDays(String today, [int length = 7]) {
    final out = <({String day, int count})>[];
    var day = today;
    for (var i = 0; i < length; i++) {
      out.insert(0, (day: day, count: days[day] ?? 0));
      day = dayBefore(day);
    }
    return out;
  }

  TasbihState _copy({
    TasbihSubject? subject,
    TasbihTarget? target,
    Map<String, int>? counts,
    Map<String, String>? texts,
    Map<String, int>? days,
    int? goal,
    bool? keepAwake,
    bool? sound,
    List<TasbihTap>? undoable,
  }) => TasbihState(
    subject: subject ?? this.subject,
    target: target ?? this.target,
    counts: counts ?? this.counts,
    texts: texts ?? this.texts,
    days: days ?? this.days,
    goal: goal ?? this.goal,
    keepAwake: keepAwake ?? this.keepAwake,
    sound: sound ?? this.sound,
    undoable: undoable ?? this.undoable,
  );

  /// [days] with only the latest [daysKept] days.
  static Map<String, int> _pruned(Map<String, int> days) {
    if (days.length <= daysKept) return days;
    final latest = days.keys.toList()..sort();
    final drop = latest.take(days.length - daysKept).toSet();
    return {
      for (final MapEntry(:key, :value) in days.entries)
        if (!drop.contains(key)) key: value,
    };
  }
}
