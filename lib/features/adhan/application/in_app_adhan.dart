import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/notifications/reminder_payload.dart';
import '../../../core/notifications/reminder_scheduler_provider.dart';
import '../../../core/time/ticking_clock.dart';
import '../../recitation/application/recitation_controller.dart';
import '../../recitation/domain/recitation_item.dart';
import '../data/adhan_notice_channel.dart';
import '../data/in_app_adhan_player.dart';
import '../domain/in_app_adhan.dart';
import 'adhan_providers.dart';

/// Whether the app plays the whole adhan itself: on iPhone, where the
/// notification at prayer time plays 30 seconds of sound at most (D-182).
/// Android plays it from its own service. Tests override it.
final inAppAdhanEnabledProvider = Provider<bool>(
  (ref) => defaultTargetPlatform == TargetPlatform.iOS,
);

/// Hears of the adhan's notification arriving. Tests override it.
final adhanNoticeChannelProvider = Provider<AdhanNoticeChannel>(
  (ref) => const PlatformAdhanNoticeChannel(),
);

/// Plays the adhan in the app. Tests override it.
final inAppAdhanPlayerProvider = Provider<InAppAdhanPlayer>((ref) {
  final player = JustAudioInAppAdhanPlayer();
  ref.onDispose(() => unawaited(player.stop()));
  return player;
});

/// Makes room for the adhan: stops a recitation that is playing, and gives it
/// back afterwards. The adhan is a second player in the same app, and the
/// system sees one app, so it never tells the recitation to give way, as it
/// does for a call or another app. Tests override it.
final adhanRecitationGateProvider = Provider<AdhanRecitationGate>(
  RecitationAdhanGate.new,
);

/// See [adhanRecitationGateProvider].
abstract interface class AdhanRecitationGate {
  /// Pauses the recitation if it is playing. Returns whether it was.
  Future<bool> pauseIfPlaying();

  /// Plays the recitation that [pauseIfPlaying] paused, unless the person
  /// has started or changed something since.
  Future<void> resume();
}

/// [AdhanRecitationGate] over the recitation controller.
class RecitationAdhanGate implements AdhanRecitationGate {
  /// Creates the gate.
  RecitationAdhanGate(this._ref);

  final Ref _ref;
  RecitationItem? _paused;

  @override
  Future<bool> pauseIfPlaying() async {
    final state = _ref.read(recitationControllerProvider);
    if (!state.playing) return false;
    _paused = state.item;
    await _ref.read(recitationControllerProvider.notifier).pause();
    return true;
  }

  @override
  Future<void> resume() async {
    final paused = _paused;
    _paused = null;
    if (paused == null) return;
    final state = _ref.read(recitationControllerProvider);
    if (state.item == paused && !state.playing) {
      await _ref.read(recitationControllerProvider.notifier).resume();
    }
  }
}

/// Whether the adhan is playing in the app now.
@immutable
class InAppAdhanState {
  /// Creates the state.
  const InAppAdhanState({this.playing = false});

  /// Whether the adhan (and the dua after it) is playing.
  final bool playing;
}

/// The whole adhan, in the app, for the notification that could play only
/// 30 seconds of it (iPhone, D-182).
final inAppAdhanProvider = NotifierProvider<InAppAdhan, InAppAdhanState>(
  InAppAdhan.new,
);

/// Starts the adhan in the app when its notification arrives with the app
/// open, or is tapped within [inAppAdhanWindow], and stops it on request.
class InAppAdhan extends Notifier<InAppAdhanState> {
  DateTime? _lastStarted;

  @override
  InAppAdhanState build() {
    if (!ref.watch(inAppAdhanEnabledProvider)) return const InAppAdhanState();
    final channel = ref.watch(adhanNoticeChannelProvider);
    final player = ref.watch(inAppAdhanPlayerProvider);
    channel.listen(_arrived);
    ref
      ..onDispose(() {
        channel.listen(null);
        unawaited(player.stop());
      })
      ..listen(reminderTapsProvider, (_, next) {
        final tap = next.value;
        if (tap != null) unawaited(_tapped(tap.payload));
      });
    // The tap that opened the app from nothing.
    final launch = ref.read(reminderSchedulerProvider).launchPayload;
    if (launch != null) scheduleMicrotask(() => unawaited(_tapped(launch)));
    return const InAppAdhanState();
  }

  /// Stops the adhan that is playing.
  Future<void> stop() => ref.read(inAppAdhanPlayerProvider).stop();

  /// The notification arrived with the app open: true when the adhan plays
  /// in the app, so the notification keeps its 30 seconds of sound to itself.
  Future<bool> _arrived(String payload) async {
    final notice = ReminderPayload.adhanNoticeOf(payload);
    if (notice == null) return false;
    final decision = await _decide(notice.at);
    AppLogger.debug('Adhan notice arrived in the foreground: ${decision.name}');
    switch (decision) {
      case InAppAdhanDecision.play:
        // The phone's silent switch silences it, as it does the notification.
        unawaited(_start(notice.fajr, respectSilentSwitch: true));
        return true;
      case InAppAdhanDecision.alreadyStarted:
        return true;
      case InAppAdhanDecision.stale || InAppAdhanDecision.off:
        return false;
    }
  }

  /// The notification was tapped. The person asked to hear it.
  Future<void> _tapped(String payload) async {
    final notice = ReminderPayload.adhanNoticeOf(payload);
    if (notice == null) return;
    final decision = await _decide(notice.at);
    AppLogger.debug('Adhan notice tapped: ${decision.name}');
    if (decision == InAppAdhanDecision.play) {
      await _start(notice.fajr, respectSilentSwitch: false);
    }
  }

  Future<InAppAdhanDecision> _decide(DateTime at) async {
    final settings = await ref.read(adhanSettingsProvider.future);
    final on =
        settings.playAdhan && ref.read(featuresProvider).has(AppFeature.adhan);
    final decision = decideInAppAdhan(
      at: at,
      now: ref.read(clockProvider)(),
      adhanOn: on,
      lastStarted: _lastStarted,
    );
    // Marked in the same turn as the decision, so a second notice of the
    // same adhan, a moment later, is told apart.
    if (decision == InAppAdhanDecision.play) _lastStarted = at;
    return decision;
  }

  Future<void> _start(bool fajr, {required bool respectSilentSwitch}) async {
    final settings = await ref.read(adhanSettingsProvider.future);
    final gate = ref.read(adhanRecitationGateProvider);
    final player = ref.read(inAppAdhanPlayerProvider);
    final paused = await gate.pauseIfPlaying();
    if (!ref.mounted) return;
    state = const InAppAdhanState(playing: true);
    try {
      // The adhan chosen for iPhone is the one the notification rings with:
      // the bundled one, the Fajr adhan at Fajr. Then the dua, if it is on.
      await player.play([
        InAppAdhanAssets.adhanOf(fajr: fajr),
        if (settings.duaAfter) InAppAdhanAssets.dua,
      ], respectSilentSwitch: respectSilentSwitch && !paused);
    } finally {
      if (ref.mounted) state = const InAppAdhanState();
      if (paused) await gate.resume();
    }
  }
}
