import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/widgets/app_snack_bar.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/hints/hints.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_hint_sheet.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/application/settings_provider.dart';
import '../../settings/domain/app_settings.dart';
import '../application/mushaf_packs.dart';
import '../application/reading_position_provider.dart';
import '../application/svg_page_providers.dart';
import '../data/svg_page_store.dart';
import 'offline_packs_section.dart';

/// Says, firmly, that the printed Mushaf needs the internet, the first time
/// in a run of the app that the page the reader is on cannot be downloaded
/// because there is no network, while the whole Mushaf is not on the
/// device; and offers to download the reading being read. "Don't remind me
/// again" turns it off. It draws nothing itself.
///
/// It tries the same download the page itself waits on, and speaks only
/// when that download cannot reach the server: a page that comes down
/// proves the internet is there, and a server that answers with an error
/// is not a missing connection. A reading whose text is the app's own
/// (Hafs) is left to `PrintedFallback`, which turns the Mushaf to text
/// offline and says why; the sheet would only add to it.
class OfflineMushafHint extends ConsumerStatefulWidget {
  /// Creates the watcher.
  const OfflineMushafHint({super.key});

  @override
  ConsumerState<OfflineMushafHint> createState() => _OfflineMushafHintState();
}

class _OfflineMushafHintState extends ConsumerState<OfflineMushafHint> {
  bool _checking = false;

  bool get _readerVisible {
    if (!mounted || !TickerMode.valuesOf(context).enabled) return false;
    final router = GoRouter.maybeOf(context);
    return router == null ||
        router.state.matchedLocation == AppRoute.reader.path;
  }

  Future<void> _check(int page) async {
    if (_checking ||
        !_readerVisible ||
        !ref.read(featuresProvider).has(AppFeature.offlineMushaf)) {
      return;
    }
    _checking = true;
    try {
      final hints = await ref.read(hintsProvider.future);
      if (!hints.allows(AppHint.offlineMushaf)) return;
      // The settings as saved, not the defaults while they load: those would
      // name a reading the person may not read.
      final settings = await ref.read(settingsProvider.future);
      if (settings.readerMode == ReaderMode.text) return;
      final edition = ref.read(printedEditionProvider);
      if (edition.matchesAppText) return;
      final pack = await ref.read(mushafPackProvider(edition).future);
      if (pack.complete || pack.active || pack.installing) return;
      final store = ref.read(svgPageStoreProvider(edition));
      if (await store.isOnDevice(page)) return;
      if (!await _offline(store, page)) return;
      final manifest = await ref.read(svgManifestProvider(edition).future);
      if (!_readerVisible || !mounted) return;
      // The person has turned on meanwhile: the page that failed is not the
      // one in front of them.
      if (ref.read(readingPositionProvider).value != page) return;
      final l10n = context.l10n;
      final digits = ref.read(digitsFormatterProvider);
      final megabytes = (manifest.downloadBytes / (1024 * 1024)).ceil();
      final download = await showAppHint(
        context,
        ref,
        hint: AppHint.offlineMushaf,
        icon: Icons.wifi_off_rounded,
        title: l10n.hintOfflineTitle,
        body: l10n.hintOfflineBody(digits(megabytes)),
        action: l10n.hintOfflineAction(edition.name(l10n.localeName)),
        dismissLabel: l10n.hintGotIt,
      );
      if (!download || !mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      try {
        await ref
            .read(mushafPackProvider(edition).notifier)
            .start(packNotificationText(edition, l10n));
      } on Object {
        messenger?.showSnackBar(AppSnackBar(l10n.packStartError));
      }
    } on Object {
      // A hint that cannot be worked out is simply not shown.
    } finally {
      _checking = false;
    }
  }

  /// Whether [page] cannot be downloaded because the server cannot be
  /// reached (see [isUnreachable]). It is the same download the page itself
  /// waits on. A page that comes down answers false; any other failure (the
  /// server answering with an error, a file failing its checksum) is thrown,
  /// so the hint is not shown for it.
  static Future<bool> _offline(SvgPageStore store, int page) async {
    try {
      await store.fetch(page);
      return false;
    } on Object catch (error) {
      if (isUnreachable(error)) return true;
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = ref.watch(readingPositionProvider).value;
    if (page != null && TickerMode.valuesOf(context).enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _check(page);
      });
    }
    return const SizedBox.shrink();
  }
}
