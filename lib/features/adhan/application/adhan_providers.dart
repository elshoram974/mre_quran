import 'dart:async';
import 'dart:ui' show Locale;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../core/downloads/checked_downloads.dart';
import '../../../core/downloads/wanted_downloads.dart';
import '../../../core/notifications/reminder_payload.dart';
import '../../../core/notifications/reminder_scheduler.dart';
import '../../../core/notifications/reminder_scheduler_provider.dart';
import '../../../core/notifications/reminder_tap.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/adhan_catalog.dart';
import '../data/adhan_platform.dart';
import '../data/adhan_repository.dart';
import '../data/ios_adhan_sounds.dart';
import '../../settings/application/settings_provider.dart';
import '../data/voice_store.dart';
import '../domain/adhan_settings.dart';
import '../domain/adhan_voice.dart';

/// Provides the adhan choices store.
final adhanRepositoryProvider = Provider<AdhanRepository>(
  (ref) => LocalAdhanRepository(SharedPreferencesAsync()),
);

/// Provides the list of voices. Tests override it.
final adhanCatalogSourceProvider = Provider<AdhanCatalogSource>(
  (ref) => const AssetAdhanCatalog(),
);

/// Puts the adhan's opening where iOS plays notification sounds from.
/// Tests override it.
final iosAdhanSoundsProvider = Provider<IosAdhanSounds>(
  (ref) => const LibraryIosAdhanSounds(),
);

/// Fetches recordings from the network. Tests override it.
final voiceFetcherProvider = Provider<VoiceFetcher>(
  (ref) => const HttpVoiceFetcher(),
);

/// Provides the saved recordings. Tests override it.
final voiceStoreProvider = Provider<VoiceStore>(
  (ref) => FileVoiceStore(
    downloads: ref.watch(checkedDownloadsProvider),
    wanted: ref.watch(wantedDownloadsProvider),
    notice: () async {
      final settings = await ref.read(settingsProvider.future);
      final l10n = lookupAppLocalizations(Locale(settings.localeCode));
      return (
        title: l10n.voiceNoticeTitle,
        body: l10n.dlNoticeBody,
        errorTitle: l10n.fileNoticeFailedTitle,
        errorBody: l10n.dlNoticeFailedBody,
      );
    },
  ),
);

/// Provides what only the platform can do. Tests override it.
final adhanPlatformProvider = Provider<AdhanPlatform>(
  (ref) => ChannelAdhanPlatform(),
);

/// What a tap on the adhan's or an alarm's notice started the app with, if
/// one did. Asked once; the launch screen waits for the answer.
final adhanLaunchProvider = FutureProvider<String?>(
  (ref) => ref.watch(adhanPlatformProvider).takeLaunchPayload(),
);

/// What the adhan's notice opens when it is tapped: the one that started the
/// app (if any), then each tap while the app runs.
///
/// A screen made anew over an app already running (the recitation keeps it
/// alive with its screen gone) cannot tell that the app is listening: it keeps
/// the tap until asked, so it is asked again at each return to the app.
final adhanTapsProvider = StreamProvider<ReminderTap>((ref) async* {
  final platform = ref.watch(adhanPlatformProvider);
  // Subscribe before asking for the launch payload: a new intent can arrive
  // while that request is in flight, and broadcast streams do not buffer it.
  final pending = StreamController<ReminderTap>();
  final subscription = platform.taps.listen(
    (payload) => pending.add(ReminderTap(payload)),
    onError: pending.addError,
  );
  Future<void> takeHeld() async {
    final held = await platform.takeLaunchPayload();
    if (held != null && !pending.isClosed) pending.add(ReminderTap(held));
  }

  AppLifecycleListener? returns;
  try {
    final launch = await ref.watch(adhanLaunchProvider.future);
    // After the first answer, which the launch screen is waiting for.
    returns = AppLifecycleListener(onResume: () => unawaited(takeHeld()));
    if (launch != null) yield ReminderTap(launch);
    yield* pending.stream;
  } finally {
    returns?.dispose();
    await subscription.cancel();
    await pending.close();
  }
});

/// Whether this phone can play the adhan by itself.
final adhanSupportedProvider = FutureProvider<bool>(
  (ref) => ref.watch(adhanPlatformProvider).isSupported(),
);

/// Whether battery saving leaves the app alone, so nothing holds the adhan
/// back. Read again whenever it is asked for afresh.
final adhanBatteryUnrestrictedProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(adhanPlatformProvider).batteryUnrestricted(),
);

/// Whether the phone's maker has a page where the app is allowed to start by
/// itself, which those phones need for the alarms to survive a restart.
final adhanAutostartProvider = FutureProvider<bool>(
  (ref) => ref.watch(adhanPlatformProvider).hasAutostartSettings(),
);

/// The announcement recordings, one for each prayer and the Friday prayer,
/// as `res/raw/announce_<name>`.
const List<String> adhanAnnouncements = [
  'announce_fajr',
  'announce_dhuhr',
  'announce_asr',
  'announce_maghrib',
  'announce_isha',
  'announce_jumuah',
];

/// Whether the app carries the announcement of every prayer. Until it does,
/// the choice to announce the prayer is not offered: it would do nothing.
final adhanAnnouncementsProvider = FutureProvider<bool>((ref) async {
  final found = await ref
      .watch(adhanPlatformProvider)
      .bundled(adhanAnnouncements);
  return found.length == adhanAnnouncements.length;
});

/// The voices the app knows about, the bundled one first.
final adhanCatalogProvider = FutureProvider<List<AdhanVoice>>(
  (ref) => ref.watch(adhanCatalogSourceProvider).load(),
);

/// How the alert behaves.
final adhanSettingsProvider =
    AsyncNotifierProvider<AdhanSettingsNotifier, AdhanSettings>(
      AdhanSettingsNotifier.new,
    );

/// Owns the saved adhan choices.
class AdhanSettingsNotifier extends AsyncNotifier<AdhanSettings> {
  @override
  Future<AdhanSettings> build() => ref.read(adhanRepositoryProvider).load();

  /// Applies [change] and saves the result.
  Future<void> change(AdhanSettings Function(AdhanSettings) change) async {
    final next = change(state.value ?? const AdhanSettings());
    state = AsyncData(next);
    await ref.read(adhanRepositoryProvider).save(next);
  }
}

/// Builds what the platform needs to play the adhan: the chosen recordings'
/// files (null for the bundled ones), what plays around the adhan, the stop
/// button's text, and what a tap on the notice opens. Falls back to the
/// bundled voice when a chosen file is gone.
Future<AdhanAlertConfig> buildAdhanConfig({
  required AdhanSettings settings,
  required List<AdhanVoice> voices,
  required VoiceStore store,
  required AppLocalizations l10n,
}) async {
  Future<String?> pathOf(String id) async {
    if (id == AdhanVoice.customId) {
      final custom = settings.customPath;
      return custom != null && File(custom).existsSync() ? custom : null;
    }
    for (final voice in voices) {
      if (voice.id == id && !voice.builtIn) {
        return (await store.fileOf(voice))?.path;
      }
    }
    return null;
  }

  return AdhanAlertConfig(
    voicePath: await pathOf(settings.voiceId),
    fajrVoicePath: await pathOf(settings.fajrVoiceId),
    announce: settings.announce,
    duaAfter: settings.duaAfter,
    duaRecording: AdhanDua.bundledRecording,
    duaPath: switch (settings.dua.voiceId) {
      final id? => await pathOf(id),
      null => null,
    },
    stopWhenFlipped: settings.stopWhenFlipped,
    stopWithVolumeKeys: settings.stopWithVolumeKeys,
    stopLabel: l10n.adhanStopAction,
    settingsLabel: l10n.notificationSettings,
    channelName: l10n.adhanChannelName,
    payload: ReminderPayload.prayerTimes,
  );
}

/// Starts the alert now, as at prayer time, so the person can hear it. Where
/// the adhan plays by itself (Android) the platform plays it, announcement,
/// adhan and dua. Elsewhere (iOS) a notification comes in a few seconds,
/// ringing with the adhan's opening, as at prayer time: that needs the
/// notification permission, which is asked for here (the person's tap asked
/// to try it). Returns false when it is refused, and nothing comes.
Future<bool> testAdhan(Ref ref, AppLocalizations l10n) async {
  final settings = await ref.read(adhanSettingsProvider.future);
  final platform = ref.read(adhanPlatformProvider);
  if (await platform.isSupported()) {
    final config = await buildAdhanConfig(
      settings: settings,
      voices: await ref.read(adhanCatalogProvider.future),
      store: ref.read(voiceStoreProvider),
      l10n: l10n,
    );
    await platform.test(
      AdhanAlarm(
        id: 0,
        at: DateTime.now(),
        title: l10n.adhanTestTitle,
        body: l10n.adhanTestBody,
        // What the next Dhuhr would play: announcement, adhan, dua.
        announce: 'dhuhr',
      ),
      config,
    );
    return true;
  }
  final scheduler = ref.read(reminderSchedulerProvider);
  // Without it the notice is dropped silently, and the button did nothing.
  if (!await scheduler.requestPermission()) return false;
  final sounds = await ref.read(iosAdhanSoundsProvider).install();
  final at = DateTime.now().add(const Duration(seconds: 3));
  await scheduler.scheduleOnce(
    id: adhanTestNotificationId,
    at: at,
    title: l10n.adhanTestTitle,
    body: l10n.adhanTestBody,
    channel: ReminderChannel.prayer,
    channelName: l10n.prayerChannelName,
    // As at prayer time: with the app open the whole adhan plays in it, and
    // a tap on the notice starts it (`InAppAdhan`).
    payload: ReminderPayload.adhanNotice(at, fajr: false),
    exact: true,
    iosSound: sounds ? LibraryIosAdhanSounds.of(fajr: false) : null,
  );
  return true;
}

/// The id of the notification that tries the alert where the adhan cannot
/// play by itself.
const int adhanTestNotificationId = 7009998;

/// Lets the adhan be tried from a widget: [testAdhan] with the widget's
/// [WidgetRef]. Returns whether it started.
final adhanTesterProvider = Provider<Future<bool> Function(AppLocalizations)>(
  (ref) =>
      (l10n) => testAdhan(ref, l10n),
);

/// Where a voice's file stands on the phone.
@immutable
sealed class VoiceStatus {
  const VoiceStatus();
}

/// Not on the phone.
class VoiceAvailable extends VoiceStatus {
  /// Creates the status. [failure] says why the last try did not work.
  const VoiceAvailable({this.failure});

  /// Why the last download failed, if it did.
  final VoiceDownloadFailure? failure;
}

/// Coming down.
class VoiceDownloading extends VoiceStatus {
  /// Creates the status, [progress] being 0 to 1.
  const VoiceDownloading(this.progress);

  /// How much has arrived.
  final double progress;
}

/// On the phone (or bundled).
class VoiceReady extends VoiceStatus {
  /// Creates the status.
  const VoiceReady();
}

/// The voices, where each stands, and which one is being listened to.
@immutable
class VoicesState {
  /// Creates the state.
  const VoicesState({
    required this.voices,
    required this.statuses,
    this.listening,
    this.previewFailed,
  });

  /// The catalogue.
  final List<AdhanVoice> voices;

  /// By voice id.
  final Map<String, VoiceStatus> statuses;

  /// The id being previewed, if any.
  final String? listening;

  /// The id whose preview could not be played, if any: said on its card until
  /// the person tries again.
  final String? previewFailed;

  /// The status of [id].
  VoiceStatus statusOf(String id) => statuses[id] ?? const VoiceAvailable();

  /// A copy with the given changes.
  VoicesState copyWith({
    Map<String, VoiceStatus>? statuses,
    String? listening,
    bool clearListening = false,
    String? previewFailed,
    bool clearPreviewFailed = false,
  }) => VoicesState(
    voices: voices,
    statuses: statuses ?? this.statuses,
    listening: clearListening ? null : (listening ?? this.listening),
    previewFailed: clearPreviewFailed
        ? null
        : (previewFailed ?? this.previewFailed),
  );
}

/// Downloads, deletes, previews and chooses voices.
final adhanVoicesProvider =
    AsyncNotifierProvider.autoDispose<AdhanVoicesNotifier, VoicesState>(
      AdhanVoicesNotifier.new,
    );

/// Owns the state of the voices.
class AdhanVoicesNotifier extends AsyncNotifier<VoicesState> {
  final Map<String, VoiceDownloadToken> _tokens = {};

  VoiceStore get _store => ref.read(voiceStoreProvider);
  AdhanPlatform get _platform => ref.read(adhanPlatformProvider);

  @override
  Future<VoicesState> build() async {
    final voices = await ref.watch(adhanCatalogProvider.future);
    final ready = await _store.downloaded(voices);
    // What was asked for before is still on its way, and is followed again.
    final store = _store;
    final coming = await store.downloading([
      for (final voice in voices)
        if (!ready.contains(voice.id)) voice,
    ]);
    // Taken now: a provider cannot be read inside the callbacks below.
    final platform = _platform;
    final ended = platform.previewEnded.listen(
      (_) => _update((state) => state.copyWith(clearListening: true)),
    );
    final failed = platform.previewFailed.listen(
      (_) => _update(
        (state) => state.copyWith(
          previewFailed: state.listening,
          clearListening: true,
        ),
      ),
    );
    // A download goes on when the page is left.
    ref.onDispose(() {
      unawaited(ended.cancel());
      unawaited(failed.cancel());
      unawaited(platform.stopPreview());
    });
    if (coming.isNotEmpty) {
      // After this state is in place.
      Future<void>.delayed(Duration.zero, () {
        if (!ref.mounted) return;
        for (final voice in voices) {
          if (coming.contains(voice.id)) unawaited(_follow(voice));
        }
      });
    }
    return VoicesState(
      voices: voices,
      statuses: {
        for (final id in coming) id: const VoiceDownloading(0),
        for (final id in ready) id: const VoiceReady(),
      },
    );
  }

  /// Changes the state, unless the page that held it has gone: a download or
  /// a pick can end after the person left the Adhan page, and the state of a
  /// provider that is gone cannot be written.
  void _update(VoicesState Function(VoicesState) change) {
    if (!ref.mounted) return;
    final current = state.value;
    if (current != null) state = AsyncData(change(current));
  }

  void _setStatus(String id, VoiceStatus status) => _update(
    (state) => state.copyWith(statuses: {...state.statuses, id: status}),
  );

  /// Downloads [voice]. It carries on when the page or the app is left.
  Future<void> download(AdhanVoice voice) async {
    if (state.value?.statusOf(voice.id) is VoiceDownloading) return;
    _setStatus(voice.id, const VoiceDownloading(0));
    await _follow(voice);
  }

  /// Follows the download of [voice] to its end.
  Future<void> _follow(AdhanVoice voice) async {
    final token = _tokens[voice.id] = VoiceDownloadToken();
    final store = _store;
    try {
      await store.download(
        voice,
        token: token,
        onProgress: (progress) =>
            _setStatus(voice.id, VoiceDownloading(progress)),
      );
      _setStatus(voice.id, const VoiceReady());
    } on VoiceDownloadException catch (error) {
      _setStatus(
        voice.id,
        VoiceAvailable(
          failure: error.failure == VoiceDownloadFailure.cancelled
              ? null
              : error.failure,
        ),
      );
    } on Object catch (error) {
      // Anything else (a TLS handshake that fails, a timeout, a full disk)
      // is a download that did not finish, and the card says so: a button
      // that does nothing is the worst answer.
      AppLogger.debug('Adhan voice download failed: ${error.runtimeType}');
      _setStatus(
        voice.id,
        const VoiceAvailable(failure: VoiceDownloadFailure.network),
      );
    } finally {
      _tokens.remove(voice.id);
    }
  }

  /// Stops a download in progress.
  void cancel(AdhanVoice voice) => _tokens[voice.id]?.cancel();

  /// Removes the saved file. If it was the chosen voice, the bundled one is
  /// chosen instead.
  Future<void> delete(AdhanVoice voice) async {
    final store = _store;
    final settings = ref.read(adhanSettingsProvider.notifier);
    if (state.value?.listening == voice.id) await stopListening();
    await store.delete(voice);
    _setStatus(voice.id, const VoiceAvailable());
    await settings.change(
      (value) => value.copyWith(
        voiceId: value.voiceId == voice.id ? AdhanVoice.defaultId : null,
        fajrVoiceId: value.fajrVoiceId == voice.id
            ? AdhanVoice.defaultFajrId
            : null,
        dua: value.dua.voiceId == voice.id ? AdhanDua.bundled : null,
      ),
    );
  }

  /// Chooses [voice] for the alert: for Fajr when it is a Fajr recording,
  /// as the dua when it is a dua, for the other prayers otherwise. It must be
  /// on the phone.
  Future<void> choose(AdhanVoice voice) async {
    if (!ref.mounted || state.value?.statusOf(voice.id) is! VoiceReady) return;
    await ref
        .read(adhanSettingsProvider.notifier)
        .change(
          (value) => switch (voice.kind) {
            AdhanKind.fajr => value.copyWith(fajrVoiceId: voice.id),
            AdhanKind.regular => value.copyWith(voiceId: voice.id),
            AdhanKind.dua => value.copyWith(
              dua: AdhanDua.parse(_duaName(voice)),
            ),
          },
        );
  }

  static String? _duaName(AdhanVoice voice) =>
      AdhanDua.values.where((dua) => dua.voiceId == voice.id).firstOrNull?.name;

  /// The catalogue voice of [dua], when it is one that is downloaded.
  AdhanVoice? duaVoice(AdhanDua dua) =>
      state.value?.voices.where((voice) => voice.id == dua.voiceId).firstOrNull;

  /// Chooses [dua] for after the adhan. One that is not on the phone yet is
  /// downloaded first and chosen once it is there.
  Future<void> chooseDua(AdhanDua dua) async {
    if (dua.voiceId != null) {
      final voice = duaVoice(dua);
      if (voice == null) return;
      if (state.value?.statusOf(voice.id) is! VoiceReady) {
        await download(voice);
        // The page may have gone while it came down; then nothing is chosen.
        if (!ref.mounted) return;
      }
      return choose(voice);
    }
    await ref
        .read(adhanSettingsProvider.notifier)
        .change((value) => value.copyWith(dua: dua));
  }

  /// Plays [voice], from the phone if it is there and from the network if not,
  /// or stops it when it is already playing.
  Future<void> toggleListening(AdhanVoice voice) async {
    final current = state.value;
    if (current == null) return;
    if (current.listening == voice.id) return stopListening();
    final platform = _platform;
    final AdhanPreviewSource source;
    if (voice.builtIn) {
      source = BundledPreview(fajr: voice.isFajr);
    } else {
      final file = await _store.fileOf(voice);
      if (!ref.mounted) return;
      source = file != null
          ? FilePreview(file.path)
          : StreamPreview(
              await _reachableUrl(voice),
              HttpVoiceFetcher.userAgent,
            );
      // Nothing plays once the page has gone.
      if (!ref.mounted) return;
    }
    _update(
      (state) => state.copyWith(listening: voice.id, clearPreviewFailed: true),
    );
    await platform.preview(source);
  }

  /// The first of [voice]'s files that answers, to listen to; the last one
  /// when none is known to.
  Future<String> _reachableUrl(AdhanVoice voice) async {
    final files = voice.files;
    final fetcher = ref.read(voiceFetcherProvider);
    for (final from in files.take(files.length - 1)) {
      if (await fetcher.reachable(Uri.parse(from.url))) {
        return from.url;
      }
    }
    return files.last.url;
  }

  /// Lets the person pick a recording from their phone, and uses it. Returns
  /// the pick so the page can say if the file was too large.
  Future<AudioPick?> pickCustom() async {
    // Read now: the person may leave the page while the picker is open, and
    // the choice still counts.
    final settings = ref.read(adhanSettingsProvider.notifier);
    final pick = await _platform.pickAudioFile();
    final path = pick?.path;
    final name = pick?.name;
    if (path != null && name != null) {
      await settings.change(
        (value) => value.copyWith(
          voiceId: AdhanVoice.customId,
          customPath: path,
          customName: name,
        ),
      );
    }
    return pick;
  }

  /// Forgets the picked file and deletes its copy. If it was in use, the
  /// bundled voice is used again.
  Future<void> deleteCustom() async {
    final notifier = ref.read(adhanSettingsProvider.notifier);
    final path = ref.read(adhanSettingsProvider).value?.customPath;
    if (state.value?.listening == AdhanVoice.customId) await stopListening();
    if (path != null) {
      final file = File(path);
      if (await file.exists()) await file.delete();
    }
    await notifier.change(
      (value) => value.copyWith(
        clearCustom: true,
        voiceId: value.voiceId == AdhanVoice.customId
            ? AdhanVoice.defaultId
            : value.voiceId,
      ),
    );
  }

  /// What [VoicesState.listening] is while [dua] is heard.
  static String listeningId(AdhanDua dua) => dua.voiceId ?? 'dua:${dua.name}';

  /// Plays the dua after the adhan in [dua]'s voice (one that is downloaded
  /// from the phone if it is there, else from the network), or stops it when
  /// it is already playing.
  Future<void> toggleListeningDua(AdhanDua dua) async {
    final current = state.value;
    if (current == null) return;
    if (dua.recording case final recording?) {
      final id = listeningId(dua);
      if (current.listening == id) return stopListening();
      _update(
        (state) => state.copyWith(listening: id, clearPreviewFailed: true),
      );
      await _platform.preview(RawPreview(recording));
      return;
    }
    final voice = duaVoice(dua);
    if (voice != null) await toggleListening(voice);
  }

  /// Plays the picked file, or stops it when it is already playing.
  Future<void> toggleListeningCustom() async {
    final current = state.value;
    final path = ref.read(adhanSettingsProvider).value?.customPath;
    if (current == null || path == null) return;
    if (current.listening == AdhanVoice.customId) return stopListening();
    _update((state) => state.copyWith(listening: AdhanVoice.customId));
    await _platform.preview(FilePreview(path));
  }

  /// Stops the preview.
  Future<void> stopListening() async {
    final platform = _platform;
    _update((state) => state.copyWith(clearListening: true));
    await platform.stopPreview();
  }
}
