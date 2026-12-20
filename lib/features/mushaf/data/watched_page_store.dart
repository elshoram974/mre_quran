import 'dart:async';

import '../domain/svg_page.dart';
import 'svg_page_store.dart';

/// What changed among a reading's pages on the device.
sealed class PageStoreChange {
  const PageStoreChange();
}

/// [page]'s files are on the device: just downloaded, or found there.
final class PageSaved extends PageStoreChange {
  /// Creates the change for [page].
  const PageSaved(this.page);

  /// The page, 1-based.
  final int page;
}

/// [page] could not be had: it may have been found damaged and dropped.
final class PageMaybeGone extends PageStoreChange {
  /// Creates the change for [page].
  const PageMaybeGone(this.page);

  /// The page, 1-based.
  final int page;
}

/// Many pages may have come or gone at once: the offline pack was unpacked,
/// or every page deleted.
final class PagesChanged extends PageStoreChange {
  /// Creates the change.
  const PagesChanged();
}

/// A page store that says when pages come onto the device or leave it, so
/// what is counted as saved stays right without reading the folder again.
///
/// It only listens to the store's own calls; nothing it stores, downloads
/// or decodes changes.
class WatchedPageStore extends SvgPageStore {
  /// Creates the store; the arguments are [SvgPageStore]'s.
  WatchedPageStore({
    required super.root,
    required super.manifest,
    super.fetch,
    super.fetchRange,
    super.ordered,
    super.index,
  });

  final StreamController<PageStoreChange> _changes =
      StreamController.broadcast();

  /// What changes among the pages on the device, as it happens.
  Stream<PageStoreChange> get changes => _changes.stream;

  void _tell(PageStoreChange change) {
    if (!_changes.isClosed) _changes.add(change);
  }

  @override
  Future<void> fetch(int page) async {
    await super.fetch(page);
    _tell(PageSaved(page));
  }

  @override
  Future<SvgPagePicture> page(int page, {double stretch = 1}) async {
    try {
      final picture = await super.page(page, stretch: stretch);
      _tell(PageSaved(page));
      return picture;
    } on PageDownloadException {
      _tell(PageMaybeGone(page));
      rethrow;
    }
  }

  @override
  Future<void> install({bool keepUnlisted = false}) async {
    try {
      await super.install(keepUnlisted: keepUnlisted);
    } finally {
      _tell(const PagesChanged());
    }
  }

  @override
  Future<void> deleteAll() async {
    try {
      await super.deleteAll();
    } finally {
      _tell(const PagesChanged());
    }
  }

  /// Stops telling of changes.
  Future<void> close() => _changes.close();
}
