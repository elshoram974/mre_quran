import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/features/app_feature.dart';
import 'package:mre_quran/core/features/features_provider.dart';
import 'package:mre_quran/core/notifications/reminder_payload.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/adhan/application/in_app_adhan.dart';
import 'package:mre_quran/features/adhan/data/adhan_notice_channel.dart';
import 'package:mre_quran/features/adhan/data/in_app_adhan_player.dart';
import 'package:mre_quran/features/adhan/domain/adhan_settings.dart';
import 'package:mre_quran/features/adhan/domain/in_app_adhan.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';

import '../../helpers/adhan_fixtures.dart';
import '../../helpers/adhkar_fixtures.dart';

/// Isha, as the clock reads it.
final DateTime _at = DateTime(2026, 12, 21, 18, 5);

void main() {
  group('decideInAppAdhan', () {
    InAppAdhanDecision at(
      Duration late, {
      bool on = true,
      DateTime? lastStarted,
    }) => decideInAppAdhan(
      at: _at,
      now: _at.add(late),
      adhanOn: on,
      lastStarted: lastStarted,
    );

    test('plays when the notice arrives at its time', () {
      expect(at(Duration.zero), InAppAdhanDecision.play);
      expect(at(const Duration(seconds: 3)), InAppAdhanDecision.play);
    });

    test('a tap inside the window plays, one after it is stale', () {
      expect(at(inAppAdhanWindow), InAppAdhanDecision.play);
      expect(
        at(inAppAdhanWindow + const Duration(seconds: 1)),
        InAppAdhanDecision.stale,
      );
      // A notice left on the lock screen for hours.
      expect(at(const Duration(hours: 3)), InAppAdhanDecision.stale);
    });

    test('a clock read earlier than the time stays inside a slack, no more '
        '(the clock may be set back)', () {
      expect(at(-inAppAdhanSlack), InAppAdhanDecision.play);
      expect(
        at(-inAppAdhanSlack - const Duration(seconds: 1)),
        InAppAdhanDecision.stale,
      );
      expect(at(const Duration(hours: -5)), InAppAdhanDecision.stale);
    });

    test('the same notice does not start the adhan twice, the next does', () {
      expect(
        at(const Duration(seconds: 5), lastStarted: _at),
        InAppAdhanDecision.alreadyStarted,
      );
      expect(
        at(
          const Duration(seconds: 5),
          lastStarted: _at.subtract(const Duration(hours: 5)),
        ),
        InAppAdhanDecision.play,
      );
    });

    test('with the adhan off nothing plays, whatever the time', () {
      expect(at(Duration.zero, on: false), InAppAdhanDecision.off);
      expect(at(const Duration(hours: 9), on: false), InAppAdhanDecision.off);
    });
  });

  group('the adhan notice payload', () {
    test('keeps the time and whether it is Fajr', () {
      final payload = ReminderPayload.adhanNotice(_at, fajr: true);
      expect(payload, startsWith('adhan-notice:'));
      expect(ReminderPayload.adhanNoticeOf(payload), (
        at: _at,
        fajr: true,
        hadith: null,
      ));
      final said = ReminderPayload.adhanNotice(_at, fajr: true, hadith: 'wudu');
      expect(ReminderPayload.adhanNoticeOf(said)?.hadith, 'wudu');
      expect(
        ReminderPayload.adhanNoticeOf(
          ReminderPayload.adhanNotice(_at, fajr: false),
        ),
        (at: _at, fajr: false, hadith: null),
      );
    });

    test('another payload is not one', () {
      for (final other in [
        ReminderPayload.prayerTimes,
        'adhan:settings',
        'adhan-notice:',
        'adhan-notice:x:fajr',
        'adhan-notice:1:other',
        'adhan-notice:1:fajr:wudu:more',
      ]) {
        expect(ReminderPayload.adhanNoticeOf(other), isNull, reason: other);
      }
    });
  });

  test('the recordings the app plays itself are in the app', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final asset in InAppAdhanAssets.all) {
      expect(File(asset).existsSync(), isTrue, reason: asset);
      expect(pubspec, contains('path: $asset\n      platforms: [ios]'));
    }
    expect(InAppAdhanAssets.dua, endsWith('dua_after_adhan_shaarawy.m4a'));
    expect(InAppAdhanAssets.adhanOf(fajr: true), InAppAdhanAssets.fajrAdhan);
    expect(InAppAdhanAssets.adhanOf(fajr: false), InAppAdhanAssets.adhan);
  });

  group('InAppAdhan', () {
    late _Channel channel;
    late _Player player;
    late _Gate gate;
    late FakeReminderScheduler scheduler;
    late MemoryAdhanRepository adhan;
    late DateTime now;
    late ProviderContainer container;

    /// Builds the app's side of it and starts listening, as the scope does.
    void start({
      bool enabled = true,
      String? launch,
      AdhanSettings settings = const AdhanSettings(),
      Features features = Features.all,
    }) {
      channel = _Channel();
      player = _Player();
      gate = _Gate();
      scheduler = FakeReminderScheduler(launch: launch);
      adhan = MemoryAdhanRepository()..settings = settings;
      now = _at;
      container = ProviderContainer(
        overrides: [
          inAppAdhanEnabledProvider.overrideWithValue(enabled),
          adhanNoticeChannelProvider.overrideWithValue(channel),
          inAppAdhanPlayerProvider.overrideWithValue(player),
          adhanRecitationGateProvider.overrideWithValue(gate),
          reminderSchedulerProvider.overrideWithValue(scheduler),
          adhanRepositoryProvider.overrideWithValue(adhan),
          clockProvider.overrideWithValue(() => now),
          initialFeaturesProvider.overrideWithValue(features),
        ],
      );
      addTearDown(container.dispose);
      container.listen(inAppAdhanProvider, (_, _) {});
    }

    String notice({bool fajr = false, DateTime? at}) =>
        ReminderPayload.adhanNotice(at ?? _at, fajr: fajr);

    Future<void> tap(String payload) async {
      scheduler.tapController.add(payload);
      await pumpEventQueue();
    }

    bool playing() => container.read(inAppAdhanProvider).playing;

    test('with the app open, the notice\'s arrival plays the whole adhan, '
        'then the dua, and the notice keeps its sound to itself', () async {
      start();
      player.hold = Completer<void>();
      expect(await channel.arrive(notice()), isTrue);
      await pumpEventQueue();
      expect(player.plays.single.assets, [
        InAppAdhanAssets.adhan,
        InAppAdhanAssets.dua,
      ]);
      // The phone's silent switch silences it, as it silences the notice.
      expect(player.plays.single.respectSilentSwitch, isTrue);
      expect(playing(), isTrue);
      player.hold!.complete();
      await pumpEventQueue();
      expect(playing(), isFalse);
    });

    test('the Fajr notice plays the Fajr adhan', () async {
      start();
      expect(await channel.arrive(notice(fajr: true)), isTrue);
      await pumpEventQueue();
      expect(player.plays.single.assets.first, InAppAdhanAssets.fajrAdhan);
    });

    test('with the dua off, the adhan plays alone', () async {
      start(settings: const AdhanSettings(duaAfter: false));
      await channel.arrive(notice());
      await pumpEventQueue();
      expect(player.plays.single.assets, [InAppAdhanAssets.adhan]);
    });

    test('a tap on the notice within the window plays it, as the person '
        'asked for it (the silent switch does not hold it)', () async {
      start();
      now = _at.add(const Duration(minutes: 3));
      await tap(notice());
      expect(player.plays, hasLength(1));
      expect(player.plays.single.respectSilentSwitch, isFalse);
    });

    test('a tap long after is ignored, and so is a late arrival', () async {
      start();
      now = _at.add(const Duration(hours: 2));
      await tap(notice());
      expect(player.plays, isEmpty);
      expect(await channel.arrive(notice()), isFalse);
      expect(player.plays, isEmpty);
    });

    test('a tap on a notice that is not the adhan\'s plays nothing', () async {
      start();
      await tap(ReminderPayload.prayerTimes);
      await tap(ReminderPayload.forCollection('morning'));
      expect(player.plays, isEmpty);
    });

    test('the banner of a notice whose adhan started in the foreground, '
        'tapped, does not start it again', () async {
      start();
      player.hold = Completer<void>();
      await channel.arrive(notice());
      await pumpEventQueue();
      await tap(notice());
      expect(player.plays, hasLength(1));
      // Nor does a second arrival of the same notice, which still says yes.
      expect(await channel.arrive(notice()), isTrue);
      await pumpEventQueue();
      expect(player.plays, hasLength(1));
    });

    test(
      'the tap that opened the app, seen again as a tap, plays once',
      () async {
        start(launch: notice());
        await pumpEventQueue();
        expect(player.plays, hasLength(1));
        await tap(notice());
        expect(player.plays, hasLength(1));
      },
    );

    test('the next prayer\'s notice plays again', () async {
      start();
      await channel.arrive(notice());
      await pumpEventQueue();
      now = _at.add(const Duration(hours: 4));
      await channel.arrive(notice(at: now));
      await pumpEventQueue();
      expect(player.plays, hasLength(2));
    });

    test(
      'with the adhan off, the notice rings as planned and nothing plays',
      () async {
        start(settings: const AdhanSettings(playAdhan: false));
        expect(await channel.arrive(notice()), isFalse);
        await tap(notice());
        expect(player.plays, isEmpty);
      },
    );

    test('with the adhan feature off, nothing plays', () async {
      start(features: const Features({AppFeature.prayerTimes}));
      expect(await channel.arrive(notice()), isFalse);
      expect(player.plays, isEmpty);
    });

    test('a recitation that is playing gives way, is not held by the silent '
        'switch, and goes on after the adhan', () async {
      start();
      gate.playing = true;
      player.hold = Completer<void>();
      await channel.arrive(notice());
      await pumpEventQueue();
      expect(gate.paused, 1);
      expect(gate.resumed, 0);
      expect(player.plays.single.respectSilentSwitch, isFalse);
      player.hold!.complete();
      await pumpEventQueue();
      expect(gate.resumed, 1);
    });

    test('a recitation that was not playing is left alone', () async {
      start();
      await channel.arrive(notice());
      await pumpEventQueue();
      expect(gate.resumed, 0);
    });

    test('stopping ends the adhan and gives the recitation back', () async {
      start();
      gate.playing = true;
      player.hold = Completer<void>();
      await channel.arrive(notice());
      await pumpEventQueue();
      await container.read(inAppAdhanProvider.notifier).stop();
      await pumpEventQueue();
      expect(player.stops, 1);
      expect(playing(), isFalse);
      expect(gate.resumed, 1);
    });

    test('off iPhone it listens to nothing', () async {
      start(enabled: false, launch: notice());
      await pumpEventQueue();
      expect(channel.handler, isNull);
      await tap(notice());
      expect(player.plays, isEmpty);
    });

    test('leaving unhooks the platform and stops the adhan', () async {
      start();
      container.dispose();
      expect(channel.handler, isNull);
      expect(player.stops, 1);
    });
  });

  group('the gate over the recitation', () {
    final item = RecitationItem(
      reciter: RecitersCatalogue.byId('alafasy')!,
      surah: 2,
      ayah: 255,
    );
    RecitationState playingNow() => RecitationState(
      queue: RecitationQueue([item]),
      status: RecitationStatus.playing,
    );

    ({_Recitation recitation, AdhanRecitationGate gate}) open(
      RecitationState state,
    ) {
      final recitation = _Recitation(state);
      final container = ProviderContainer(
        overrides: [
          recitationControllerProvider.overrideWith(() => recitation),
        ],
      );
      addTearDown(container.dispose);
      container.read(recitationControllerProvider);
      return (
        recitation: recitation,
        gate: container.read(adhanRecitationGateProvider),
      );
    }

    test('a recitation that plays is paused and played again', () async {
      final h = open(playingNow());
      expect(await h.gate.pauseIfPlaying(), isTrue);
      await h.gate.resume();
      expect(h.recitation.asked, ['pause', 'resume']);
    });

    test('an idle recitation is left alone', () async {
      final h = open(const RecitationState());
      expect(await h.gate.pauseIfPlaying(), isFalse);
      await h.gate.resume();
      expect(h.recitation.asked, isEmpty);
    });

    test('one the person played again meanwhile is not played twice', () async {
      final h = open(playingNow());
      await h.gate.pauseIfPlaying();
      h.recitation.state = playingNow();
      await h.gate.resume();
      expect(h.recitation.asked, ['pause']);
    });
  });

  test('on Android the app starts no player of its own', () {
    expect(defaultTargetPlatform, isNot(TargetPlatform.iOS));
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(inAppAdhanEnabledProvider), isFalse);
  });
}

class _Channel implements AdhanNoticeChannel {
  Future<bool> Function(String payload)? handler;

  @override
  void listen(Future<bool> Function(String payload)? onArrived) =>
      handler = onArrived;

  /// iOS asking whether the app plays the adhan for a notification.
  Future<bool> arrive(String payload) => handler!(payload);
}

typedef _Play = ({List<String> assets, bool respectSilentSwitch});

class _Player implements InAppAdhanPlayer {
  final List<_Play> plays = [];
  int stops = 0;

  /// When set, a play lasts until it completes.
  Completer<void>? hold;

  @override
  Future<void> play(
    List<String> assets, {
    required bool respectSilentSwitch,
  }) async {
    plays.add((assets: assets, respectSilentSwitch: respectSilentSwitch));
    await hold?.future;
  }

  @override
  Future<void> stop() async {
    stops++;
    final held = hold;
    if (held != null && !held.isCompleted) held.complete();
  }
}

class _Gate implements AdhanRecitationGate {
  bool playing = false;
  int paused = 0;
  int resumed = 0;

  @override
  Future<bool> pauseIfPlaying() async {
    if (playing) paused++;
    return playing;
  }

  @override
  Future<void> resume() async => resumed++;
}

/// A recitation controller that plays or not, and says what it was asked.
class _Recitation extends RecitationController {
  _Recitation(this.start);

  final RecitationState start;
  final List<String> asked = [];

  @override
  RecitationState build() => start;

  @override
  Future<void> pause() async {
    asked.add('pause');
    state = RecitationState(
      queue: state.queue,
      status: RecitationStatus.paused,
    );
  }

  @override
  Future<void> resume() async => asked.add('resume');
}
