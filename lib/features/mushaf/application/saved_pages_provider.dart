import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../settings/domain/app_settings.dart';
import '../data/saved_pages_reader.dart';
import '../data/svg_page_store.dart';
import '../data/watched_page_store.dart';
import '../domain/saved_pages.dart';
import 'svg_page_providers.dart';

/// Which printed pages of each reading are on the device.
///
/// The folder is read once, then kept up to date from what the page store
/// says it saved or dropped, so asking again costs nothing.
final savedPagesProvider =
    AsyncNotifierProvider.family<SavedPagesNotifier, SavedPages, MushafEdition>(
      SavedPagesNotifier.new,
      // A folder that cannot be read is not read again and again; it says so
      // and offers to try again.
      retry: (_, _) => null,
    );

/// Keeps the record of a reading's pages on the device.
///
/// A page that arrives is added at the cost of looking at its two files; a
/// page that may have gone, the offline pack being unpacked, or every page
/// being deleted, has the folder read again, in one listing off the main
/// isolate. The record shown stays while it is read.
class SavedPagesNotifier extends AsyncNotifier<SavedPages> {
  /// Creates the record of [edition].
  SavedPagesNotifier(this.edition);

  /// The reading whose pages are counted.
  final MushafEdition edition;

  /// Changes told before the first reading of the folder was in place.
  final List<PageStoreChange> _early = [];

  bool _reading = false;
  bool _readAgain = false;

  SvgPageStore get _store => ref.read(svgPageStoreProvider(edition));

  @override
  Future<SavedPages> build() async {
    final store = ref.watch(svgPageStoreProvider(edition));
    _early.clear();
    if (store is WatchedPageStore) {
      final changes = store.changes.listen(_onChange);
      ref.onDispose(changes.cancel);
    }
    listenSelf((_, next) {
      if (!next.hasValue || _early.isEmpty) return;
      final early = [..._early];
      _early.clear();
      early.forEach(_onChange);
    });
    final manifest = await ref.watch(svgManifestProvider(edition).future);
    return SavedPagesReader.read(store, manifest);
  }

  void _onChange(PageStoreChange change) {
    final current = state.value;
    if (current == null) {
      if (!state.hasError) _early.add(change);
      return;
    }
    switch (change) {
      case PageSaved(:final page) when !current.contains(page):
        unawaited(_add(page));
      case PageMaybeGone(:final page) when current.contains(page):
        unawaited(_readAll());
      case PagesChanged():
        unawaited(_readAll());
      case PageSaved() || PageMaybeGone():
      // Already known.
    }
  }

  Future<void> _add(int page) async {
    try {
      final store = _store;
      final manifest = await ref.read(svgManifestProvider(edition).future);
      if (!ref.mounted) return;
      final bytes = await SavedPagesReader.bytesOf(store, manifest, page);
      if (!ref.mounted || bytes == null) return;
      final current = state.value;
      if (current != null) {
        state = AsyncData(current.withPage(page, bytes: bytes));
      }
    } on Object catch (error) {
      AppLogger.debug('Saved page not counted: ${error.runtimeType}');
    }
  }

  /// Reads the folder again; a call made while it is read reads it once
  /// more afterwards.
  Future<void> _readAll() async {
    if (_reading) {
      _readAgain = true;
      return;
    }
    _reading = true;
    try {
      do {
        _readAgain = false;
        final store = _store;
        final manifest = await ref.read(svgManifestProvider(edition).future);
        if (!ref.mounted) return;
        final saved = await SavedPagesReader.read(store, manifest);
        if (!ref.mounted) return;
        if (saved != state.value) state = AsyncData(saved);
      } while (_readAgain);
    } on Object catch (error) {
      AppLogger.debug('Saved pages not read: ${error.runtimeType}');
    } finally {
      _reading = false;
    }
  }
}
