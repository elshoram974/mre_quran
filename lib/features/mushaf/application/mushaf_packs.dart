import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/downloads/download_job.dart';
import '../../../core/network/network_status.dart';
import '../../settings/domain/app_settings.dart';
import '../data/pack_downloader.dart';
import '../data/svg_page_store.dart';
import '../data/watched_page_store.dart';
import 'svg_page_providers.dart';

/// How much of the printed Mushaf is on the device for reading without a
/// connection, and what the download is doing now.
@immutable
class PackProgress {
  /// Creates the progress: [done] of [total] page files on the device.
  const PackProgress({
    required this.done,
    required this.total,
    required this.active,
    this.bytes = 0,
    this.transfer = 0,
    this.start = 0,
    this.installing = false,
    this.paused = false,
    this.failed = false,
    this.waiting = false,
    this.noInternet = false,
  });

  /// Bytes the files take on the device.
  final int bytes;

  /// Page files on the device.
  final int done;

  /// Page files the whole Mushaf needs.
  final int total;

  /// Whether the download is running: some of its parts are still on the
  /// way.
  final bool active;

  /// How far the running download has come, 0–1: the share of the bytes it
  /// asked for that have arrived.
  final double transfer;

  /// Share of the page files that were on the device when the running
  /// download began, 0–1: where [transfer] starts from.
  final double start;

  /// Whether downloaded archives are being checked and unpacked.
  final bool installing;

  /// Whether the person paused the download: nothing runs, the pages that
  /// arrived are kept, and [MushafPack.start] carries on from them.
  final bool paused;

  /// Whether the last download ended with a part that could not be fetched.
  final bool failed;

  /// Whether the download is with the system, waiting for the internet: it
  /// starts there by itself.
  final bool waiting;

  /// Whether what [failed] did so for want of a working connection.
  final bool noInternet;

  /// Share of the pages on the device, 0–1.
  double get fraction => total == 0 ? 0 : done / total;

  /// How far the reading has come to being whole on the phone, 0–1: the one
  /// figure the ring, the bar and the percent all show, so they never
  /// disagree.
  ///
  /// A page file is half done once its bytes have arrived and whole once it
  /// has been checked and kept. The download and the unpacking that follows
  /// it so move one figure, which goes on rising when the last part has
  /// arrived and only the unpacking is left. At rest it is [fraction].
  double get overall {
    if (!active && !installing) return fraction;
    final arrived = math.max(start + (1 - start) * transfer, fraction);
    return ((math.min(arrived, 1) + fraction) / 2).clamp(0, 1);
  }

  /// Whether every page is there.
  bool get complete => done >= total;

  /// Whether nothing is running and only some pages are there.
  bool get partial =>
      !active && !installing && done > 0 && !complete && !paused && !failed;

  /// A copy with the given fields replaced.
  PackProgress copyWith({
    int? done,
    bool? active,
    int? bytes,
    double? transfer,
    double? start,
    bool? installing,
    bool? paused,
    bool? failed,
    bool? waiting,
    bool? noInternet,
  }) => PackProgress(
    done: done ?? this.done,
    total: total,
    active: active ?? this.active,
    bytes: bytes ?? this.bytes,
    transfer: transfer ?? this.transfer,
    start: start ?? this.start,
    installing: installing ?? this.installing,
    paused: paused ?? this.paused,
    failed: failed ?? this.failed,
    waiting: waiting ?? this.waiting,
    noInternet: noInternet ?? this.noInternet,
  );

  @override
  bool operator ==(Object other) =>
      other is PackProgress &&
      other.done == done &&
      other.total == total &&
      other.active == active &&
      other.bytes == bytes &&
      other.transfer == transfer &&
      other.start == start &&
      other.installing == installing &&
      other.paused == paused &&
      other.failed == failed &&
      other.waiting == waiting &&
      other.noInternet == noInternet;

  @override
  int get hashCode => Object.hash(
    done,
    total,
    active,
    bytes,
    transfer,
    start,
    installing,
    paused,
    failed,
    waiting,
    noInternet,
  );
}

/// Provides the downloader of Mushaf packs. Tests override it.
final packDownloaderProvider = Provider<PackDownloader>(
  (ref) => BackgroundPackDownloader(),
);

/// Counts the taps on a download's notification, so the app can open the
/// downloads page. Listened to from the start of the app.
final packNotificationTapsProvider = StreamProvider<int>((ref) {
  var taps = 0;
  return ref.watch(packDownloaderProvider).notificationTaps.map((_) => ++taps);
});

/// The state of the offline pack of each edition of the printed Mushaf.
final mushafPackProvider =
    AsyncNotifierProvider.family<MushafPack, PackProgress, MushafEdition>(
      MushafPack.new,
    );

/// Takes up what is left of an edition's download from before: unpacks what
/// still waits in its archives, and asks the system again for a download
/// asked for that it no longer holds. Says whether there was either. The
/// system downloader finishes a download even when the app is closed; nothing
/// then unpacks it until the app runs again. The reader asks for this once it
/// has drawn its first page, so the Mushaf is ready offline without the
/// settings being opened.
final waitingPackProvider = FutureProvider.family<bool, MushafEdition>((
  ref,
  edition,
) async {
  final store = ref.read(svgPageStoreProvider(edition));
  if (!await store.hasArchives() && await store.wanted() == null) {
    return false;
  }
  // The pack's own state does both, and keeps count as it goes.
  await ref.read(mushafPackProvider(edition).future);
  return true;
});

/// Asks the system again, with no screen, for what it no longer holds of every
/// reading the person asked for: a part whose download failed while the app was
/// closed is asked for by no one else. Says whether any reading is still on its
/// way.
Future<bool> carryOnDownloads(ProviderContainer container) async {
  // Switched off, nothing more is fetched. What was asked stays kept, and the
  // app asks for it once the switch is on again.
  final features = await container.read(featureStoreProvider).load();
  if (!features.has(AppFeature.offlineMushaf)) return false;
  final downloader = container.read(packDownloaderProvider);
  var waiting = false;
  for (final edition in MushafEditions.all) {
    try {
      final store = container.read(svgPageStoreProvider(edition));
      final asked = await store.wanted();
      if (asked == null) continue;
      final group = MushafPack.groupOf(edition);
      final request = await store.wantedRequest();
      if (request == null) continue;
      // What the system still holds goes on by itself.
      if ((await downloader.pending(group)).isEmpty) {
        await store.install(keepUnlisted: true);
        if (await store.filesOnDevice() >= await store.packFileCount()) {
          await store.setWanted(null);
          continue;
        }
        final missing = await store.missing();
        // Stopped while what is missing was worked out, or while the system
        // took the parts: this runs beside the app.
        if (await store.wantedRequest() != request) continue;
        if (missing.isNotEmpty) {
          await downloader.enqueue(group, missing, asked, request: request);
          if (await store.wantedRequest() == null) {
            await downloader.cancel(group);
            continue;
          }
        }
      }
      waiting = true;
    } on Object catch (error) {
      AppLogger.debug('Pack carry-on failed: ${error.runtimeType}');
      waiting = true;
    }
  }
  return waiting;
}

/// A download that just stopped; [serial] tells one stop from the next.
typedef PackFailure = ({MushafEdition edition, bool noInternet, int serial});

/// The last download that stopped, for the app to say so wherever the person
/// is.
final packFailureProvider = NotifierProvider<PackFailures, PackFailure?>(
  PackFailures.new,
);

/// Keeps the last [PackFailure].
class PackFailures extends Notifier<PackFailure?> {
  int _serial = 0;

  @override
  PackFailure? build() => null;

  void _tell(MushafEdition edition, {required bool noInternet}) =>
      state = (edition: edition, noInternet: noInternet, serial: ++_serial);
}

/// Downloads the whole printed Mushaf so it works offline, keeps count of
/// what is on the device, and deletes it.
///
/// The Mushaf comes from two archives, downloaded in parts of about 4 MB,
/// several at a time. The system, not the app, downloads them, so the
/// download carries on when the app is closed. Each part holds whole page
/// files: as soon as one arrives its pages are checked and kept, while the
/// next parts still come down, so a download that stops keeps every page
/// it brought. If the app was closed meanwhile, the parts that arrived are
/// unpacked the next time it opens. Asked for without a connection, the
/// download waits with the system for one; dropped by the system before it
/// ended, it is asked for again when the app next runs, until every page is
/// here or the person pauses or stops it.
class MushafPack extends AsyncNotifier<PackProgress> {
  /// Creates the pack of [edition].
  MushafPack(this.edition);

  /// The edition this pack holds.
  final MushafEdition edition;

  SvgPageStore get _store => ref.read(svgPageStoreProvider(edition));
  PackDownloader get _downloader => ref.read(packDownloaderProvider);

  /// Name of the download group of [edition].
  static String groupOf(MushafEdition edition) => edition.downloadGroup;

  /// Name of this pack's download group.
  String get group => groupOf(edition);

  /// How long finished files are gathered before the disk is read again.
  @visibleForTesting
  static Duration settleDelay = const Duration(milliseconds: 1200);

  /// The waits before a download that failed is asked for again while the app
  /// is open. After the last it rests until the app is come back to.
  @visibleForTesting
  static List<Duration> retryDelays = const [
    Duration(seconds: 15),
    Duration(minutes: 1),
    Duration(minutes: 5),
  ];

  Timer? _retrying;

  /// The tries in a row that brought nothing.
  int _retries = 0;

  /// How often a stopped download's notification is taken down.
  @visibleForTesting
  static Duration dismissDelay = const Duration(seconds: 3);

  /// How many times over: the system posts one update for each part taken
  /// back, a few a second, so a whole reading's go on for half a minute.
  static const int _dismissRounds = 20;

  Timer? _dismissing;

  /// How often the pages on the device are counted while archives are
  /// being unpacked.
  @visibleForTesting
  static Duration installPoll = const Duration(seconds: 1);

  Timer? _timer;
  bool _dirty = false;
  bool _installing = false;

  /// Set by [pause]; kept until the download starts again or is stopped.
  bool _paused = false;

  /// Set by a pause, a stop or a delete, until the next start: what had
  /// arrived is still unpacked, but quietly, and nothing that ends late is
  /// taken for a download.
  bool _halted = false;

  /// Gathers pages saved by reading before they are counted.
  Timer? _counting;

  /// Set when a part ended without arriving; kept until the next start.
  bool _failed = false;
  bool _noInternet = false;

  /// How far each part of the running download has come, by its path.
  final Map<String, double> _transfers = {};

  /// How many bytes each part of the running download is, by its path.
  final Map<String, int> _sizes = {};

  /// The parts of the running download that have ended, by their paths, and
  /// whether each arrived.
  final Map<String, bool> _ended = {};

  /// Share of the page files on the device when the running download began.
  double _start = 0;

  /// Counts the downloads started and stopped, once when asked for and once
  /// when the system has taken the change in. A reading of the disk begun
  /// before is out of date by the time it ends, and is read again: a pause
  /// read late would otherwise undo the download carried on after it.
  int _run = 0;

  /// Set while [start] hands the parts to the system. A reading of the disk
  /// then would find none running yet; it waits for the hand-over instead.
  Future<void>? _handing;

  /// Set while a stop is taking the parts back from the system, which takes
  /// one after another. They are still listed meanwhile, so a reading of the
  /// disk, and a new hand-over, wait for it.
  Future<void>? _stopping;

  /// Counts the times the download was paused, stopped or deleted. A hand-over
  /// begun before one is left undone, however far it had got.
  int _stops = 0;

  /// The most times one unpacking goes round for parts that arrived while it
  /// ran. Each round takes every part there is; the bound only guards
  /// against a part that can never be taken away.
  static const int _rounds = 8;

  @override
  Future<PackProgress> build() async {
    // The notifier object outlives a refresh; what it knew of a past run does not.
    _paused = false;
    _halted = false;
    _failed = false;
    _noInternet = false;
    _retries = 0;
    final results = _downloader.results.listen(_onResult);
    final transfers = _downloader.transfers.listen(_onTransfer);
    final stops = _downloader.stops.listen((stop) => unawaited(_onStop(stop)));
    // The system goes on downloading while the app is away. Whatever screen
    // shows the pack, what finished meanwhile is collected when the app
    // comes back.
    final lifecycle = AppLifecycleListener(
      onResume: () => unawaited(refresh()),
    );
    // A page saved by reading is part of what is on the device too.
    final store = _store;
    final pages = store is WatchedPageStore
        ? store.changes.listen(_onPageChange)
        : null;
    ref.onDispose(() {
      pages?.cancel();
      _counting?.cancel();
      results.cancel();
      transfers.cancel();
      stops.cancel();
      lifecycle.dispose();
      _timer?.cancel();
      _retrying?.cancel();
      _dismissing?.cancel();
    });
    // Before the downloader is first asked anything, which has it try again
    // what failed while the app was closed.
    if (await _store.wanted() case final asked?) {
      _downloader.describe(group, asked);
    }
    final progress = await _read();
    // Archives that arrived while the app was closed are unpacked now, and
    // the pack says so from its first state: it is not missing, only being
    // made ready.
    if (await _store.hasArchives()) {
      unawaited(_install().then((_) => _takeUp()));
      return progress.copyWith(installing: true);
    }
    unawaited(future.then((_) => _takeUp(), onError: (Object _) {}));
    return progress;
  }

  /// Asks the system again for a download the person asked for that it no
  /// longer holds, such as one iOS dropped when the app was swiped away.
  /// Once, when the pack is first read: a part that fails later waits for the
  /// next run, not for another try at once.
  Future<void> _takeUp() async {
    if (!ref.mounted ||
        !ref.read(featuresProvider).has(AppFeature.offlineMushaf)) {
      return;
    }
    try {
      final asked = await _store.wanted();
      final current = state.value;
      if (asked == null || current == null) return;
      if (current.complete) return await _forgetWhenWhole();
      if (current.active) {
        // Held since the app was closed: the pack says what it waits for.
        await _askServer();
        if (ref.mounted && _unanswered) _showWaiting();
        return;
      }
      if (current.installing || current.paused) return;
      // Already agreed to: nothing is asked at launch.
      await start(asked, ask: false);
    } on Object catch (error) {
      AppLogger.debug('Pack take-up failed: ${error.runtimeType}');
    }
  }

  Future<bool> _offline() async =>
      await ref.read(networkKindProvider)() == NetworkKind.offline;

  /// The server did not answer although the phone says it is connected. The
  /// system holds the download all the same, so it is said to wait; cleared
  /// once a part moves.
  bool _unanswered = false;

  /// Whether the download cannot start: no connection, or one that leads
  /// nowhere.
  Future<bool> _cutOff() async => _unanswered || await _offline();

  /// Asks the archives' server, when the phone says it is connected.
  Future<void> _askServer() async {
    if (await _offline()) return;
    final manifest = await ref.read(svgManifestProvider(edition).future);
    if (!ref.mounted) return;
    final answers = ref.read(serverAnswersProvider);
    _unanswered = !await answers(manifest.archives.first.url);
  }

  Future<PackProgress> _read() async {
    final run = _run;
    final running = await _running();
    final done = await _store.filesOnDevice();
    final total = await _store.packFileCount();
    final bytes = await _store.bytesOnDevice();
    // A part whose end was heard may still be listed for a moment.
    var active = running.any((path) => !_ended.containsKey(path));
    // Parts the system still holds of a download nobody asks for any more (a
    // pause or a stop it did not take in full) are taken back again, rather
    // than shown as a download that started by itself.
    if (active &&
        run == _run &&
        _handing == null &&
        _stopping == null &&
        await _store.wantedRequest() == null) {
      active = false;
      unawaited(_cancelLeftovers());
    }
    // The app was closed while the system went on downloading. What is still
    // on the way is learnt from the system, so the progress moves again, on
    // from the pages already kept.
    final learnt = active && _sizes.isEmpty
        ? {for (final path in running) path: await _store.bytesOf(path)}
        : null;
    if (run == _run && _handing == null) {
      if (!active) {
        // What ended stays known until the next start: a part the system
        // still lists for a moment is not taken for a new download.
        _transfers.clear();
        _sizes.clear();
      } else if (learnt != null && _sizes.isEmpty) {
        _start = total == 0 ? 0 : done / total;
        _sizes.addAll(learnt);
      }
    }
    return PackProgress(
      done: done,
      total: total,
      active: active,
      bytes: bytes,
      transfer: _transfer,
      start: _start,
      paused: _paused && !active && done < total,
      failed: _failed && !active,
      noInternet: _noInternet && !active,
      waiting: active && await _cutOff(),
    );
  }

  Future<void> _cancelLeftovers() async {
    try {
      // Asked for again meanwhile: they are wanted.
      if (_handing != null || await _store.wantedRequest() != null) return;
      await _downloader.cancel(group);
    } on Object catch (error) {
      AppLogger.debug('Pack leftovers not cancelled: ${error.runtimeType}');
    }
  }

  /// Pages came onto the device or left it outside a download: count again,
  /// once they have settled.
  void _onPageChange(PageStoreChange change) {
    final current = state.value;
    if (current == null || current.active || current.installing) return;
    // Every page is counted already: reading a whole Mushaf changes nothing.
    if (change is PageSaved && current.complete) return;
    _counting?.cancel();
    _counting = Timer(settleDelay, () => unawaited(_recount()));
  }

  Future<void> _recount() async {
    final current = state.value;
    if (!ref.mounted ||
        current == null ||
        current.active ||
        current.installing) {
      return;
    }
    try {
      await _show();
    } on Object catch (error) {
      AppLogger.debug('Pack not counted: ${error.runtimeType}');
    }
  }

  /// The parts the system still holds of the pack's download. A downloader
  /// that cannot say counts as idle: the reader must still be able to see
  /// what is on the device and start a download.
  Future<List<String>> _running() async {
    try {
      return await _downloader.pending(group);
    } on Object catch (error) {
      AppLogger.debug('Pack downloader state failed: ${error.runtimeType}');
      return const [];
    }
  }

  /// How far the download has come as a whole: its parts' bytes that have
  /// arrived, over all of them.
  double get _transfer {
    var total = 0;
    var arrived = 0.0;
    for (final MapEntry(key: path, value: size) in _sizes.entries) {
      total += size;
      arrived += size * (_transfers[path] ?? 0);
    }
    return total == 0 ? 0 : arrived / total;
  }

  void _set(PackProgress progress) {
    final before = state.value;
    if (!ref.mounted || before == null) return;
    state = AsyncData(progress);
    if (progress.failed && !progress.active && !before.failed) {
      _retryLater();
      ref
          .read(packFailureProvider.notifier)
          ._tell(edition, noInternet: progress.noInternet);
    }
  }

  /// Asks again in a while for what a failed download did not bring: a slow
  /// or dropped connection should not end it for good.
  void _retryLater() {
    _retrying?.cancel();
    if (_retries >= retryDelays.length) return;
    _retrying = Timer(retryDelays[_retries], () {
      if (!ref.mounted || _halted || !(state.value?.failed ?? false)) return;
      // Still unpacking what did arrive: asked once that is done.
      if (state.value?.installing ?? false) return _retryLater();
      _retries++;
      unawaited(_takeUp());
    });
  }

  /// Reads the state afresh and shows it. When a download started or
  /// stopped while it was read, what was read is out of date: it is read
  /// again.
  Future<void> _show() async {
    while (ref.mounted) {
      if (_handing ?? _stopping case final busy?) {
        await busy;
        continue;
      }
      final run = _run;
      final progress = await _read();
      if (run == _run && _handing == null && _stopping == null) {
        return _set(progress);
      }
    }
  }

  void _onTransfer(PackTransfer transfer) {
    if (transfer.group != group) return;
    if (transfer.held) return unawaited(_showHeld());
    if (!_sizes.containsKey(transfer.path)) return;
    // A part tried again starts from nothing; the progress does not go back
    // with it.
    if (transfer.fraction <= (_transfers[transfer.path] ?? 0)) return;
    _transfers[transfer.path] = transfer.fraction;
    _unanswered = false;
    final current = state.value;
    if (current != null && current.active) {
      _set(current.copyWith(transfer: _transfer, waiting: false));
    }
  }

  /// A part was cancelled. When the app did not ask for it, the person
  /// pressed Cancel on the notification: that stops the download as the
  /// app's own button does. The system takes back only the parts it knows the
  /// notification by, so the rest is stopped here.
  Future<void> _onStop(PackStop stop) async {
    if (stop.group != group || !(state.value?.active ?? false)) return;
    final stops = _stops;
    try {
      final request = await _store.wantedRequest();
      // With no request kept, it was forgotten already, unless the next one
      // is just being handed over.
      if (request == null ? _handing != null : request != stop.request) return;
      // A connection that dropped can end a part as cancelled too.
      if (!ref.mounted || await _offline()) return;
      if (!ref.mounted || stops != _stops) return;
      if (state.value?.active ?? false) await cancel();
    } on Object catch (error) {
      AppLogger.debug('Pack stop failed: ${error.runtimeType}');
    }
  }

  /// A part waits to be tried again: without a connection, the download says
  /// it is waiting for one.
  Future<void> _showHeld() async {
    if (!await _cutOff()) return;
    final current = state.value;
    if (current != null && current.active) {
      _set(current.copyWith(waiting: true));
    }
  }

  /// A file ended: note it, and read the disk once things have settled.
  void _onResult(PackFileResult result) {
    if (result.group != group) return;
    // A part that fails while the download is being stopped is no failure.
    if (!result.ok && (_halted || _stopping != null)) return;
    if (result.ok) {
      _retries = 0;
      _transfers[result.path] = 1;
      _unanswered = false;
    } else {
      _failed = true;
      _noInternet |= result.noInternet;
    }
    _ended[result.path] = result.ok;
    final current = state.value;
    if (current != null &&
        current.active &&
        _sizes.isNotEmpty &&
        _sizes.keys.every(_ended.containsKey)) {
      // The last part has ended: nothing is left to pause, only the
      // unpacking of what arrived, which the progress goes on to show.
      _set(
        current.copyWith(
          active: false,
          transfer: _transfer,
          installing:
              !_halted && (current.installing || _ended.containsValue(true)),
          failed: _failed,
          noInternet: _noInternet,
          waiting: false,
        ),
      );
    }
    _dirty = true;
    if (_timer?.isActive ?? false) return;
    _timer = Timer(settleDelay, _settle);
  }

  Future<void> _settle() async {
    _dirty = false;
    await _install();
    // More may have ended while the disk was being read.
    if (_dirty && ref.mounted) _timer = Timer(settleDelay, _settle);
  }

  /// Unpacks any archive that has arrived, then counts again.
  Future<void> _install() async {
    // One unpacking at a time; a second call would only wait on the first.
    if (_installing || !ref.mounted) return;
    if (await _store.hasArchives()) {
      _installing = true;
      final current = state.value;
      if (current != null && !_halted) {
        _set(current.copyWith(installing: true));
      }
      // Unpacking and checking 1,208 files takes a while. Counting the pages
      // as they land shows it moving, so it never looks stuck.
      final watch = Timer.periodic(installPoll, (_) => _countInstalled());
      try {
        // Parts that arrive meanwhile are unpacked in the same go, so the
        // pack does not rest between two of them.
        for (
          var round = 0;
          round < _rounds && ref.mounted && await _store.hasArchives();
          round++
        ) {
          await _store.install();
        }
      } on Object catch (error) {
        // Whatever was unpacked stays; the rest is downloaded again.
        AppLogger.debug('Pack install failed: ${error.runtimeType}');
      } finally {
        watch.cancel();
        _installing = false;
      }
    }
    if (!ref.mounted) return;
    await _show();
    await _forgetWhenWhole();
  }

  /// All of it is here: nothing is left to ask the system for again.
  Future<void> _forgetWhenWhole() async {
    if (!ref.mounted || !(state.value?.complete ?? false)) return;
    await _store.setWanted(null);
  }

  Future<void> _countInstalled() async {
    if (!ref.mounted) return;
    final done = await _store.filesOnDevice();
    final current = state.value;
    if (current == null || !current.installing) return;
    // Parts still on their way while others are unpacked: the download is
    // running, and can be paused or stopped.
    if (!current.active && !_halted) {
      final running = [
        for (final path in await _running())
          if (!_ended.containsKey(path)) path,
      ];
      if (running.isNotEmpty && await _store.wantedRequest() != null) {
        for (final path in running) {
          _sizes[path] ??= await _store.bytesOf(path);
        }
        final latest = state.value;
        if (!ref.mounted || latest == null || _halted) return;
        return _set(latest.copyWith(done: done, active: true));
      }
    }
    final latest = state.value;
    if (latest == null || !latest.installing) return;
    _set(latest.copyWith(done: done));
  }

  /// Reads everything again and collects what finished while the app was
  /// away. Called when the app comes back to the front.
  Future<void> refresh() async {
    if (state.value == null) return;
    try {
      await _downloader.resume();
      // The connection that led nowhere may lead somewhere now.
      if (_unanswered) await _askServer();
    } on Object catch (error) {
      AppLogger.debug('Pack downloader resume failed: ${error.runtimeType}');
    }
    await _install();
    // A download that stopped is taken up again: it was said it would be.
    if (ref.mounted && (state.value?.failed ?? false)) await _takeUp();
  }

  /// Downloads what is still missing, with notifications described by
  /// [text]. Safe to call again for a partial download: it carries on. Needs
  /// no connection: the system holds the download until there is one, and the
  /// progress says it is waiting. With [ask] false the permission for
  /// notifications is not asked for. [onWaiting] is told as soon as the
  /// request is kept and there is no network to start on.
  Future<void> start(
    PackNotificationText text, {
    bool ask = true,
    void Function()? onWaiting,
  }) async {
    final current = state.value;
    if (current == null || current.active || current.installing) return;
    // Asked for by the person, the tries begin again.
    if (ask) _retries = 0;
    _retrying?.cancel();
    _run++;
    _paused = false;
    _halted = false;
    _failed = false;
    _noInternet = false;
    _transfers.clear();
    _sizes.clear();
    _ended.clear();
    _start = current.fraction;
    _set(
      current.copyWith(
        active: true,
        transfer: 0,
        start: _start,
        paused: false,
        failed: false,
        noInternet: false,
        waiting: false,
      ),
    );
    final List<PackFile>? missing;
    try {
      missing = await _handOver(text, ask: ask, onWaiting: onWaiting);
    } on Object {
      await _show();
      rethrow;
    }
    // Paused or stopped meanwhile, which has said so itself.
    if (missing == null) return;
    // Every page file is on the device, or waits in an archive.
    if (missing.isEmpty) return _install();
    if (await _cutOff()) _showWaiting();
  }

  /// Says the download waits for the internet, while nothing of it has moved.
  void _showWaiting() {
    final current = state.value;
    if (current != null && current.active && current.transfer == 0) {
      _set(current.copyWith(waiting: true));
    }
  }

  /// Hands the parts still missing to the system, and returns them: none
  /// when every page file is on the device or waits in an archive, and null
  /// when the person paused or stopped the download meanwhile.
  Future<List<PackFile>?> _handOver(
    PackNotificationText text, {
    required bool ask,
    void Function()? onWaiting,
  }) async {
    final stops = _stops;
    bool stopped() => stops != _stops;
    // One hand-over at a time: one being undone must not take back the parts
    // of the next.
    while (_handing != null || _stopping != null) {
      await (_handing ?? _stopping);
    }
    if (stopped()) return null;
    final handed = Completer<void>();
    _handing = handed.future;
    try {
      if (ask) await _downloader.requestNotifications();
      await _askServer();
      final cutOff = await _cutOff();
      final missing = await _store.missing(askServer: !cutOff);
      if (stopped()) return null;
      // Kept before the hand-over, which takes seconds for a whole reading:
      // closing the app meanwhile does not lose the request.
      final request = await _store.setWanted(text);
      if (stopped()) {
        await _store.setWanted(null);
        return null;
      }
      if (missing.isNotEmpty) {
        if (cutOff) {
          _showWaiting();
          onWaiting?.call();
        }
        _sizes.addAll({for (final file in missing) file.path: file.bytes});
        await _downloader.enqueue(group, missing, text, request: request);
        // Stopped while the system was taking the parts: taken back.
        if (stopped()) {
          await _downloader.cancel(group);
          return null;
        }
        // A part that fails with the app closed is asked for again.
        unawaited(ref.read(downloadJobProvider).keep());
      }
      return missing;
    } finally {
      _run++;
      _handing = null;
      handed.complete();
    }
  }

  /// Pauses the download. The parts that arrived are kept and counted; the
  /// ones still on the way are dropped, and [start] asks only for what is
  /// missing, so a pause also survives the app being closed (it then reads as
  /// a partly downloaded reading).
  Future<void> pause() async {
    final current = state.value;
    if (current == null || !current.active) return;
    _run++;
    _stops++;
    _paused = true;
    _showStopped(paused: true);
    await _takeBack();
    await _install();
  }

  /// Stops the download for good, keeping the pages already on the device.
  Future<void> cancel() async {
    _run++;
    _stops++;
    _paused = false;
    _failed = false;
    _noInternet = false;
    _showStopped(paused: false);
    await _takeBack();
    await _show();
  }

  /// Stops the download and deletes the pages.
  Future<void> delete() async {
    _run++;
    _stops++;
    _paused = false;
    _failed = false;
    _noInternet = false;
    _showStopped(paused: false);
    await _takeBack();
    await _store.deleteAll();
    _run++;
    await _show();
  }

  /// Says at once that nothing is downloading: taking a whole reading's parts
  /// back takes the system a while, and the button pressed must be seen to
  /// work. The progress falls back to the pages kept, which is where carrying
  /// on starts from.
  void _showStopped({required bool paused}) {
    _halted = true;
    _retrying?.cancel();
    _retries = 0;
    _transfers.clear();
    _sizes.clear();
    _ended.clear();
    final current = state.value;
    if (current == null) return;
    _set(
      current.copyWith(
        active: false,
        paused: paused,
        installing: false,
        failed: false,
        noInternet: false,
        transfer: 0,
        waiting: false,
      ),
    );
  }

  /// Forgets the request and takes its parts back from the system.
  Future<void> _takeBack() async {
    while (_stopping != null) {
      await _stopping;
    }
    final done = Completer<void>();
    _stopping = done.future;
    try {
      await _store.setWanted(null);
      await _downloader.cancel(group);
    } finally {
      _run++;
      _stopping = null;
      done.complete();
    }
    _dismissing?.cancel();
    if (!ref.mounted) return;
    _dismissing = Timer.periodic(dismissDelay, (timer) {
      if (timer.tick >= _dismissRounds) timer.cancel();
      unawaited(_dismiss(timer));
    });
  }

  /// A download asked for again meanwhile keeps its notification.
  Future<void> _dismiss(Timer rounds) async {
    try {
      if (_handing != null || await _store.wantedRequest() != null) {
        return rounds.cancel();
      }
      if (ref.mounted) await _downloader.dismissNotification(group);
    } on Object catch (error) {
      AppLogger.debug('Pack notification kept: ${error.runtimeType}');
    }
  }
}
