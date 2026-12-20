import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/remote_config/remote_values_provider.dart';
import '../../settings/application/settings_provider.dart';
import '../../settings/domain/app_settings.dart';
import '../data/svg_manifest_parser.dart';
import '../data/svg_page_store.dart';
import '../data/watched_page_store.dart';
import '../domain/svg_manifest.dart';
import '../domain/svg_page.dart';

/// The editions offered: every one, less those Remote Config hid from
/// everyone (`disabled_mushaf_editions`). Hafs is never hidden: it is the
/// app's own text.
final availableEditionsProvider = Provider<List<MushafEdition>>((ref) {
  final hidden = ref.watch(
    remoteValuesProvider.select((values) => values.disabledEditions),
  );
  return [
    for (final edition in MushafEditions.all)
      if (edition == MushafEditions.hafs || !hidden.contains(edition.id))
        edition,
  ];
});

/// The reading whose printed pages the reader shows: the one chosen, or
/// Hafs while the one chosen is hidden from afar. The choice is kept, and
/// comes back once the edition does.
final printedEditionProvider = Provider<MushafEdition>((ref) {
  final chosen = ref.watch(
    settingsProvider.select(
      (settings) => settings.value?.mushafEdition ?? MushafEditions.hafs,
    ),
  );
  return ref.watch(availableEditionsProvider).contains(chosen)
      ? chosen
      : MushafEditions.hafs;
});

/// The list of an edition's page files and their checksums: the bundled
/// one, served from the host Remote Config names for it
/// (`mushaf_media_hosts`) when it names one.
final svgManifestProvider = FutureProvider.family<SvgManifest, MushafEdition>((
  ref,
  edition,
) async {
  final host = ref.watch(
    remoteValuesProvider.select((values) => values.mediaHosts[edition.id]),
  );
  final manifest = SvgManifestParser.parse(
    await rootBundle.loadString(edition.manifestAsset),
  );
  return host == null
      ? manifest
      : manifest.servedFrom(host.base, archives: host.archives);
});

/// Provides the page file store of an edition. Tests override it.
///
/// It tells of the pages it saves and drops (see [WatchedPageStore]), so the
/// count of what is on the device (`savedPagesProvider`) stays right.
final svgPageStoreProvider = Provider.family<SvgPageStore, MushafEdition>((
  ref,
  edition,
) {
  final store = WatchedPageStore(
    root: getApplicationSupportDirectory,
    manifest: () => ref.read(svgManifestProvider(edition).future),
    ordered: edition.linesInDrawingOrder,
    index: () => rootBundle.loadString(edition.indexAsset),
  );
  ref.onDispose(store.close);
  return store;
});

/// Which page to prepare, and how far to spread its lines: [stretch] is the
/// page's height in thousandths of its printed height, so 1000 is as
/// printed.
typedef SvgPageRequest = ({int page, int stretch});

/// A printed page ready to paint, downloaded on first use.
///
/// The pages used last stay ready after their views are gone (see
/// [RecentPages]), so turning back, or on to a page made ready ahead of the
/// reader, shows it at once.
///
/// A page that fails is not tried again by itself: Riverpod's own retry
/// would download it over and over while offline, and show the old failure
/// while it does. The page view's retry button, and the reader's offline
/// fallback, try it again when there is reason to.
final svgPageProvider = FutureProvider.autoDispose
    .family<SvgPagePicture, SvgPageRequest>((ref, request) async {
      final edition = ref.watch(printedEditionProvider);
      // Taken before the wait: the provider may be rebuilt (a retry) or gone
      // by the time the page is ready, and its ref with it.
      final recent = ref.read(recentPagesProvider);
      final picture = await ref
          .watch(svgPageStoreProvider(edition))
          .page(request.page, stretch: request.stretch / 1000);
      // Only a page that was prepared, by a build still current, is kept; a
      // failure is tried afresh.
      if (ref.mounted) {
        final link = ref.keepAlive();
        var current = true;
        void release() {
          if (current) link.close();
        }

        // Once this build is gone (the page made anew, or let go), its hold
        // must do nothing. Riverpod disposes a provider by its name: the
        // hold of a page already gone would let go of the page made since
        // in its place, and close the hold of the view showing it, which
        // then throws on every build ("a subscription that was closed").
        ref.onDispose(() {
          current = false;
          recent.drop(request, release);
        });
        recent.hold(request, release);
      }
      return picture;
    }, retry: (_, _) => null);

/// Provides the list of pages kept ready.
final recentPagesProvider = Provider<RecentPages>((ref) => RecentPages());

/// Keeps the pages used last ready to paint, and lets the oldest go once
/// there are more than [capacity]. A prepared page is about half a
/// megabyte.
class RecentPages {
  /// Creates the list, keeping up to [capacity] pages.
  RecentPages({this.capacity = 16});

  /// How many pages stay ready.
  final int capacity;

  final Map<SvgPageRequest, void Function()> _held = {};

  /// Keeps [request] ready, as the page used last, until [release] is
  /// called: that lets the page go once nothing shows it.
  void hold(SvgPageRequest request, void Function() release) {
    _held.remove(request)?.call();
    _held[request] = release;
    while (_held.length > capacity) {
      _held.remove(_held.keys.first)!();
    }
  }

  /// Forgets the hold of [request] when it is still [release], without
  /// calling it: the page it kept is already gone.
  void drop(SvgPageRequest request, void Function() release) {
    if (identical(_held[request], release)) _held.remove(request);
  }
}
