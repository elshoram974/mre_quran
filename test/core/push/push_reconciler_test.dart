import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/push/push_reconciler.dart';

import '../../helpers/fake_push.dart';

void main() {
  late FakePush push;
  late MemoryPushRecordStore store;

  setUp(() {
    push = FakePush();
    store = MemoryPushRecordStore();
  });

  Future<void> run({
    bool wanted = true,
    bool allowed = true,
    String language = 'ar',
    bool debug = false,
  }) =>
      PushReconciler(platform: push, store: store, debugBuild: debug).reconcile(
        wanted: wanted,
        allowed: allowed,
        language: language,
        channelName: 'Announcements',
      );

  test('a debug build joins only the test topic', () async {
    expect(pushTopics(language: 'en', debugBuild: true), {'debug'});
    await run(debug: true);
    expect(push.take(), ['+debug']);
  });

  test('switched off or not allowed, and never joined: not a word', () async {
    await run(wanted: false);
    await run(allowed: false);
    expect(push.calls, isEmpty);
  });

  test('allowed later, it joins; what is joined is not asked again', () async {
    await run(allowed: false);
    await run();
    expect(push.take(), ['+all', '+lang_ar']);
    await run();
    expect(push.take(), isEmpty);
  });

  test(
    'a change of language joins the new topic, then leaves the old',
    () async {
      await run();
      push.take();
      await run(language: 'en');
      expect(push.take(), ['+lang_en', '-lang_ar']);
    },
  );

  test('switched off, it leaves every topic and stops', () async {
    await run();
    push.take();
    await run(wanted: false);
    expect(push.take(), ['-all', '-lang_ar', 'stop']);
    expect(store.record.asked, isEmpty);
    expect(store.record.tokenHash, isNull);
    await run(wanted: false);
    expect(push.calls, isEmpty);
  });

  test(
    'a leave that fails is tried again, without asking for a token',
    () async {
      await run();
      push
        ..take()
        ..online = false;
      await run(wanted: false);
      expect(store.record.asked, {'all', 'lang_ar'});
      push
        ..calls.clear()
        ..online = true;
      await run(wanted: false);
      expect(push.calls, ['-all', '-lang_ar', 'stop']);
      expect(store.record.asked, isEmpty);
    },
  );

  test('a token not deleted is tried again', () async {
    await run();
    push.take();
    push.stops = false;
    await run(wanted: false);
    expect(push.take(), ['-all', '-lang_ar', 'stop']);
    push.stops = true;
    await run(wanted: false);
    expect(push.take(), ['stop']);
    await run(wanted: false);
    expect(push.calls, isEmpty);
  });

  test('a join that fails is tried again', () async {
    push.online = false;
    await run();
    push
      ..take()
      ..online = true;
    await run();
    expect(push.take(), ['+all', '+lang_ar']);
  });

  test('a new token, as on a restored phone, joins again', () async {
    await run();
    push
      ..take()
      ..currentToken = 'token-2';
    await run();
    expect(push.take(), ['+all', '+lang_ar']);
    expect(store.record.tokenHash, isNot(contains('token-2')));
  });

  test('quick switches end on the last one', () async {
    final reconciler = PushReconciler(
      platform: push,
      store: store,
      debugBuild: false,
    );
    await Future.wait([
      for (final wanted in [true, false, true])
        reconciler.reconcile(
          wanted: wanted,
          allowed: true,
          language: 'ar',
          channelName: 'x',
        ),
    ]);
    expect(store.record.joined, {'all', 'lang_ar'});
  });

  test('a phone with no push service is left alone', () async {
    push.present = false;
    await run();
    expect(push.calls, isEmpty);
  });
}
