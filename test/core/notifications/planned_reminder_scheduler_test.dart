import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/notifications/notice_plan.dart';
import 'package:mre_quran/core/notifications/planned_reminder_scheduler.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler.dart';

import '../../helpers/adhkar_fixtures.dart';

class _MemoryStore implements NoticeStore {
  String? text;

  @override
  Future<String?> read() async => text;

  @override
  Future<void> write(String value) async => text = value;
}

/// The phone: keeps what it is given, by id, and drops what is cancelled.
class _Phone extends FakeReminderScheduler {
  final Map<int, DateTime> pending = {};
  final List<String> calls = [];

  @override
  Future<void> scheduleOnce({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required ReminderChannel channel,
    required String channelName,
    required String payload,
    bool exact = false,
    String? iosSound,
    bool silent = false,
    String? settingsLabel,
    String? voice,
  }) async {
    calls.add('once $id');
    pending[id] = at;
  }

  @override
  Future<void> schedule({
    required int id,
    required int minutes,
    required String title,
    required String body,
    required String channelName,
    required String payload,
    int? weekday,
    int? dayOfMonth,
    ReminderChannel channel = ReminderChannel.adhkar,
    String? settingsLabel,
    String? voice,
  }) async {
    calls.add('repeat $id');
    pending[id] = DateTime(2100);
  }

  @override
  Future<void> cancel(int id) async {
    calls.add('cancel $id');
    pending.remove(id);
  }

  @override
  Future<Set<int>> pendingIds() async => pending.keys.toSet();
}

void main() {
  var now = DateTime(2026, 12, 9, 6);
  late _Phone phone;
  late _MemoryStore store;

  PlannedReminderScheduler planner({
    int limit = 5,
    Set<int> renewal = const {},
  }) => PlannedReminderScheduler(
    inner: phone,
    store: store,
    budget: NoticeBudget(limit),
    renewalIds: renewal,
    now: () => now,
  );

  Future<void> once(
    PlannedReminderScheduler s,
    int id,
    Duration after,
    ReminderChannel channel, {
    String title = 't',
  }) => s.scheduleOnce(
    id: id,
    at: now.add(after),
    title: title,
    body: 'b',
    channel: channel,
    channelName: 'c',
    payload: 'p',
  );

  setUp(() {
    now = DateTime(2026, 12, 9, 6);
    phone = _Phone();
    store = _MemoryStore();
  });

  group('NoticePlan.select', () {
    NoticeEntry entry(int id, int hours, ReminderChannel channel) =>
        NoticeEntry.once(
          id: id,
          at: now.add(Duration(hours: hours)),
          title: 't',
          body: 'b',
          channel: channel,
          channelName: 'c',
          payload: 'p',
        );

    test('keeps the best by priority inside a day, then by time', () {
      final kept = NoticePlan.select(
        [
          entry(1, 2, ReminderChannel.fasting),
          entry(2, 3, ReminderChannel.adhkar),
          entry(3, 4, ReminderChannel.prayer),
          entry(4, 5, ReminderChannel.iqama),
          entry(5, 1, ReminderChannel.alarm),
        ],
        now: now,
        budget: 3,
      );
      expect([for (final e in kept) e.id], [5, 3, 4]);
    });

    test('a far high-priority one does not push out a near low one', () {
      final kept = NoticePlan.select(
        [
          entry(1, 2, ReminderChannel.fasting),
          entry(2, 24 * 6, ReminderChannel.prayer),
        ],
        now: now,
        budget: 1,
      );
      expect(kept.single.id, 1);
    });

    test('an occasion weeks off keeps its place in a full budget', () {
      final kept = NoticePlan.select(
        [
          entry(1, 2, ReminderChannel.prayer),
          entry(2, 24 * 6, ReminderChannel.prayer),
          entry(3, 24 * 60, ReminderChannel.occasions),
        ],
        now: now,
        budget: 2,
      );
      expect([for (final e in kept) e.id], [1, 3]);
    });

    test('past entries are never kept; repeating ones always fit', () {
      final kept = NoticePlan.select(
        [
          entry(1, -1, ReminderChannel.prayer),
          const NoticeEntry.repeating(
            id: 2,
            minutes: 8 * 60,
            title: 't',
            body: 'b',
            channel: ReminderChannel.adhkar,
            channelName: 'c',
            payload: 'p',
          ),
        ],
        now: now,
        budget: 5,
      );
      expect(kept.single.id, 2);
      expect(kept.single.nextAfter(now), DateTime(2026, 12, 9, 8));
    });

    test('a weekly and a monthly entry find their next day', () {
      const weekly = NoticeEntry.repeating(
        id: 1,
        minutes: 600,
        weekday: DateTime.friday,
        title: 't',
        body: 'b',
        channel: ReminderChannel.adhkar,
        channelName: 'c',
        payload: 'p',
      );
      const monthly = NoticeEntry.repeating(
        id: 2,
        minutes: 600,
        dayOfMonth: 3,
        title: 't',
        body: 'b',
        channel: ReminderChannel.custom,
        channelName: 'c',
        payload: 'p',
      );
      expect(weekly.nextAfter(now), DateTime(2026, 12, 11, 10));
      expect(monthly.nextAfter(now), DateTime(2027, 1, 3, 10));
    });
  });

  group('PlannedReminderScheduler', () {
    test('gives the phone no more than the budget, best first', () async {
      final s = planner(limit: 3);
      await once(s, 1, const Duration(hours: 1), ReminderChannel.fasting);
      await once(s, 2, const Duration(hours: 2), ReminderChannel.adhkar);
      await once(s, 3, const Duration(hours: 3), ReminderChannel.adhkar);
      await once(s, 4, const Duration(hours: 4), ReminderChannel.prayer);
      expect(phone.pending.keys.toSet(), {2, 3, 4});
      expect(s.state.wanted, {1, 2, 3, 4});
      expect(s.plannedUntil, now.add(const Duration(hours: 4)));
    });

    test('what was held back is handed over after earlier ones fire', () async {
      final s = planner(limit: 2);
      await once(s, 1, const Duration(hours: 1), ReminderChannel.prayer);
      await once(s, 2, const Duration(hours: 2), ReminderChannel.prayer);
      await once(s, 3, const Duration(hours: 30), ReminderChannel.prayer);
      expect(phone.pending.keys.toSet(), {1, 2});
      // One and two have fired: the phone dropped them.
      now = now.add(const Duration(hours: 3));
      phone.pending.clear();
      await s.replan();
      expect(phone.pending.keys.toSet(), {3});
      expect(s.plannedUntil, isNull);
    });

    test('a past or fired entry is never given again', () async {
      final s = planner();
      await once(s, 1, const Duration(minutes: 10), ReminderChannel.prayer);
      now = now.add(const Duration(hours: 1));
      phone.pending.clear();
      phone.calls.clear();
      await s.replan();
      expect(phone.calls, isEmpty);
      expect(s.state.wanted, isEmpty);
      // Asked again with a past time: ignored.
      await s.scheduleOnce(
        id: 1,
        at: now.subtract(const Duration(minutes: 5)),
        title: 't',
        body: 'b',
        channel: ReminderChannel.prayer,
        channelName: 'c',
        payload: 'p',
      );
      expect(phone.pending, isEmpty);
      expect(phone.calls, isEmpty);
    });

    test('the same id replaces; an unchanged entry is not touched', () async {
      final s = planner();
      await once(s, 1, const Duration(hours: 1), ReminderChannel.prayer);
      await once(s, 1, const Duration(hours: 1), ReminderChannel.prayer);
      expect(phone.calls, ['once 1']);
      await once(
        s,
        1,
        const Duration(hours: 1),
        ReminderChannel.prayer,
        title: 'new',
      );
      expect(phone.calls, ['once 1', 'once 1']);
      expect(phone.pending, hasLength(1));
    });

    test('cancelling forgets the wanted entry; held ones come back', () async {
      final s = planner(limit: 1);
      await once(s, 1, const Duration(hours: 1), ReminderChannel.prayer);
      await once(s, 2, const Duration(hours: 2), ReminderChannel.adhkar);
      expect(phone.pending.keys, [1]);
      await s.cancel(1);
      await s.replan();
      expect(phone.pending.keys, [2]);
    });

    test(
      'pendingIds also names what is held back, so features clear it',
      () async {
        final s = planner(limit: 1);
        await once(s, 1, const Duration(hours: 1), ReminderChannel.prayer);
        await once(s, 2, const Duration(hours: 2), ReminderChannel.adhkar);
        expect(await s.pendingIds(), {1, 2});
      },
    );

    test('the plan survives a restart and plans nothing twice', () async {
      final first = planner(limit: 2);
      await once(first, 1, const Duration(hours: 1), ReminderChannel.prayer);
      await once(first, 2, const Duration(hours: 2), ReminderChannel.prayer);
      await once(first, 3, const Duration(hours: 40), ReminderChannel.prayer);
      await first.flush();
      phone.calls.clear();
      // A new process, a new planner, the same phone and the same store.
      final second = planner(limit: 2);
      await second.replan();
      expect(phone.calls, isEmpty);
      expect(second.state.wanted, {1, 2, 3});
      expect(second.state.held, {1, 2});
      expect(second.plannedUntil, now.add(const Duration(hours: 2)));
    });

    test('a phone that lost its list is given it again', () async {
      final s = planner();
      await once(s, 1, const Duration(hours: 1), ReminderChannel.prayer);
      phone.pending.clear();
      await planner().replan();
      expect(phone.pending.keys, [1]);
    });

    test('a changed time zone gives repeating entries again', () async {
      final s = planner();
      await s.schedule(
        id: 9,
        minutes: 9 * 60,
        title: 't',
        body: 'b',
        channelName: 'c',
        payload: 'p',
      );
      await s.flush();
      phone.calls.clear();
      await planner().replan();
      expect(phone.calls, isEmpty);
      final offset = now.timeZoneOffset.inMinutes;
      store.text = store.text!.replaceFirst(
        '"offset":$offset',
        '"offset":${offset + 60}',
      );
      await planner().replan();
      expect(phone.calls, ['repeat 9']);
    });

    test('a moved clock takes back what no longer belongs', () async {
      final s = planner();
      await once(s, 1, const Duration(hours: 1), ReminderChannel.prayer);
      now = now.add(const Duration(hours: 2));
      await s.replan();
      expect(s.state.wanted, isEmpty);
      expect(s.state.held, isEmpty);
    });

    test('an unreadable plan is dropped, not fatal', () async {
      store.text = 'not json';
      final s = planner();
      await once(s, 1, const Duration(hours: 1), ReminderChannel.prayer);
      expect(phone.pending.keys, [1]);
    });

    test(
      'the renewal notice follows the last one given while some wait',
      () async {
        final s = planner(limit: 3, renewal: {99});
        await once(s, 1, const Duration(hours: 1), ReminderChannel.prayer);
        await once(s, 2, const Duration(hours: 2), ReminderChannel.prayer);
        await once(s, 3, const Duration(hours: 3), ReminderChannel.prayer);
        await once(s, 99, const Duration(hours: 4), ReminderChannel.prayer);
        // Room is 2 (one slot is the renewal's).
        expect(phone.pending.keys.toSet(), {1, 2, 99});
        expect(
          phone.pending[99],
          now.add(const Duration(hours: 2, minutes: 1)),
        );
      },
    );
  });
}
