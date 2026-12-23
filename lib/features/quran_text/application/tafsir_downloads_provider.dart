import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../core/downloads/checked_downloads.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/settings_provider.dart';
import '../data/tafsir_book_store.dart';
import '../domain/tafsir_book.dart';
import 'tafsir_books_provider.dart';

/// How much of a classical tafsir is on the device, and what its download is
/// doing now.
@immutable
class TafsirDownload {
  /// Creates the state: [surahs] of [totalSurahs] on the device.
  const TafsirDownload({
    required this.surahs,
    required this.totalSurahs,
    required this.bytes,
    required this.totalBytes,
    this.active = false,
    this.offline = false,
    this.failed = false,
  });

  /// Surahs on the device.
  final int surahs;

  /// Surahs the book has.
  final int totalSurahs;

  /// Bytes of the surahs on the device.
  final int bytes;

  /// Bytes of the whole book.
  final int totalBytes;

  /// Whether the download is running.
  final bool active;

  /// Whether the last download stopped because the server could not be
  /// reached.
  final bool offline;

  /// Whether the last download stopped for another reason.
  final bool failed;

  /// Whether every surah is on the device.
  bool get complete => surahs >= totalSurahs;

  /// Whether some surahs are on the device, but not all.
  bool get partial => surahs > 0 && !complete;

  /// Share of the book's bytes on the device, 0–1.
  double get fraction => totalBytes == 0 ? 0 : bytes / totalBytes;
}

/// The download of each classical tafsir. It is read again each time its page
/// opens, as surahs also arrive by being read, and a running download goes on
/// when the page is left or the app closed.
final tafsirDownloadProvider = AsyncNotifierProvider.autoDispose
    .family<TafsirDownloader, TafsirDownload, TafsirBook>(TafsirDownloader.new);

/// Downloads a whole tafsir, stops, and deletes it.
class TafsirDownloader extends AsyncNotifier<TafsirDownload> {
  /// Creates the downloader of [book].
  TafsirDownloader(this.book);

  /// The book.
  final TafsirBook book;

  final Set<int> _kept = {};
  Future<void>? _running;
  Completer<void>? _stop;

  @override
  Future<TafsirDownload> build() async {
    final store = ref.watch(tafsirBookStoreProvider);
    final kept = await store.kept(book);
    _kept
      ..clear()
      ..addAll(kept);
    var coming = false;
    try {
      coming = (await store.fetching(book)).isNotEmpty;
    } on Object catch (error) {
      AppLogger.debug('Tafsir downloads not read: ${error.runtimeType}');
    }
    // Asked for before the app was closed: followed again, once this state is
    // in place.
    if (coming) {
      Future<void>.delayed(Duration.zero, () {
        if (ref.mounted) unawaited(start(ask: false));
      });
    }
    return _state(active: coming);
  }

  TafsirDownload _state({
    bool active = false,
    bool offline = false,
    bool failed = false,
  }) => TafsirDownload(
    surahs: _kept.length,
    totalSurahs: book.files.length,
    bytes: _kept.fold(0, (sum, surah) => sum + book.files[surah - 1].bytes),
    totalBytes: book.files.fold(0, (sum, file) => sum + file.bytes),
    active: active,
    offline: offline,
    failed: failed,
  );

  /// Downloads the surahs not yet on the device; those there are kept. A call
  /// while it runs waits for the same download. With [ask] false, following
  /// one asked for before, the notification permission is not asked for.
  Future<void> start({bool ask = true}) =>
      _running ??= _download(ask).whenComplete(() => _running = null);

  Future<DownloadNotice> _notice() async {
    final settings = await ref.read(settingsProvider.future);
    final l10n = lookupAppLocalizations(Locale(settings.localeCode));
    return (
      title: l10n.tafsirNoticeTitle,
      body: l10n.dlNoticeBody,
      errorTitle: l10n.fileNoticeFailedTitle,
      errorBody: l10n.dlNoticeFailedBody,
    );
  }

  Future<void> _download(bool ask) async {
    final stop = _stop = Completer<void>();
    await future;
    // Kept alive to the end, so leaving the page does not drop the download.
    final alive = ref.keepAlive();
    final store = ref.read(tafsirBookStoreProvider);
    final missing = [
      for (var surah = 1; surah <= book.files.length; surah++)
        if (!_kept.contains(surah)) surah,
    ];
    TafsirDownloadException? error;
    state = AsyncData(_state(active: true));
    try {
      if (ask) await store.downloads?.requestNotifications();
    } on Object catch (failure) {
      AppLogger.debug('Tafsir: no notification (${failure.runtimeType})');
    }
    try {
      await store.downloadBook(
        book,
        missing,
        notice: await _notice(),
        onSaved: (surah) {
          _kept.add(surah);
          if (ref.mounted) state = AsyncData(_state(active: true));
        },
        stopped: stop.future,
      );
    } on TafsirDownloadException catch (failure) {
      error = failure;
    } on Object catch (failure) {
      AppLogger.debug('Tafsir download failed: ${failure.runtimeType}');
      error = TafsirDownloadException('${failure.runtimeType}');
    }
    if (ref.mounted) {
      state = AsyncData(
        _state(
          offline: error?.unreachable ?? false,
          failed: error != null && !error.unreachable,
        ),
      );
    }
    alive.close();
  }

  /// Stops the running download, keeping the surahs that arrived.
  Future<void> stop() async {
    final stop = _stop;
    if (stop != null && !stop.isCompleted) stop.complete();
    await _running;
  }

  /// Deletes the book from the device.
  Future<void> delete() async {
    await stop();
    await ref.read(tafsirBookStoreProvider).delete(book);
    _kept.clear();
    if (ref.mounted) state = AsyncData(_state());
  }
}
