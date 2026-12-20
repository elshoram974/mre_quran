import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/hints/hints.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/network/network_status.dart';
import '../../../core/widgets/app_hint_sheet.dart';
import '../../../core/widgets/app_warning_dialog.dart';
import '../../privacy/application/privacy_providers.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/application/settings_provider.dart';
import '../../settings/domain/app_settings.dart';
import '../../startup/application/startup_providers.dart';
import '../application/mushaf_packs.dart';
import '../application/printed_fallback.dart';
import '../application/printed_reminder_provider.dart';
import '../application/reading_position_provider.dart';
import '../application/svg_page_providers.dart';
import '../data/svg_page_store.dart';
import '../domain/printed_reminder.dart';
import 'offline_packs_section.dart';
import 'saved_pages_summary.dart';

/// Offers to download the printed Mushaf of the reading being read, on the
/// occasions [printedReminderProvider] names, while the reader is on screen
/// and the Mushaf is not on the device: a sheet that says it is saved page by
/// page and how it differs from the typeset text, and, when the sheet is put
/// away, a warning of what will not work without it. "Don't remind me again"
/// turns it off. It draws nothing itself.
///
/// A Hafs page that cannot be had offline is reported by `PrintedFallback`,
/// which turns the Mushaf to text. Another reading has no text to stand in,
/// so its missing page is noticed here.
class PrintedMushafReminder extends ConsumerStatefulWidget {
  /// Creates the watcher.
  const PrintedMushafReminder({super.key});

  @override
  ConsumerState<PrintedMushafReminder> createState() =>
      _PrintedMushafReminderState();
}

class _PrintedMushafReminderState extends ConsumerState<PrintedMushafReminder> {
  bool _busy = false;

  /// Whether the reader is what the person sees: its tab, with no screen,
  /// sheet, dialog or changed privacy policy over it.
  bool get _readerVisible {
    if (!mounted || !TickerMode.valuesOf(context).enabled) return false;
    if (ref.read(pendingPolicyProvider) != null) return false;
    if (Navigator.of(context, rootNavigator: true).canPop()) return false;
    final router = GoRouter.maybeOf(context);
    return router == null ||
        router.state.matchedLocation == AppRoute.reader.path;
  }

  Future<void> _check() async {
    if (_busy ||
        !_readerVisible ||
        !ref.read(featuresProvider).has(AppFeature.offlineMushaf)) {
      return;
    }
    _busy = true;
    try {
      // The settings as saved, not the defaults while they load: those would
      // name a reading the person may not read.
      final settings = await ref.read(settingsProvider.future);
      if (!mounted) return;
      final reminder = ref.read(printedReminderProvider.notifier);
      final readingText = settings.readerMode == ReaderMode.text;
      await reminder.opened(
        readingText: readingText,
        standingIn: readingText && settings.textUntilOnline,
      );
      if (!mounted) return;
      await _probe(settings);
      if (!mounted || ref.read(printedReminderProvider) == null) return;
      await _offer();
    } on Object {
      // An offer that cannot be worked out is simply not made.
    } finally {
      _busy = false;
    }
  }

  /// Reports the outage when the page of a reading without stand-in text
  /// cannot be downloaded because the server cannot be reached.
  Future<void> _probe(AppSettings settings) async {
    final reminder = ref.read(printedReminderProvider.notifier);
    final edition = ref.read(printedEditionProvider);
    final page = ref.read(readingPositionProvider).value;
    if (page == null ||
        !reminder.watchesOutage ||
        settings.readerMode != ReaderMode.printed ||
        edition.matchesAppText) {
      return;
    }
    final hints = await ref.read(hintsProvider.future);
    if (!mounted || hints.dismissed.contains(AppHint.printedMushaf)) return;
    final pack = await ref.read(mushafPackProvider(edition).future);
    if (!mounted || pack.complete || pack.active || pack.installing) return;
    final store = ref.read(svgPageStoreProvider(edition));
    if (await store.isOnDevice(page)) return;
    try {
      // The same download the page itself waits on.
      await store.fetch(page);
    } on Object catch (error) {
      // A server answering with an error is not a missing connection.
      if (isUnreachable(error) && mounted) await reminder.outage();
    }
  }

  Future<void> _offer() async {
    final reminder = ref.read(printedReminderProvider.notifier);
    final hints = await ref.read(hintsProvider.future);
    if (!mounted) return;
    final edition = ref.read(printedEditionProvider);
    final pack = await ref.read(mushafPackProvider(edition).future);
    if (!mounted) return;
    // A download already asked for is on its way, whatever the system holds
    // of it now.
    final asked = await ref.read(svgPageStoreProvider(edition)).wanted();
    if (!mounted) return;
    if (hints.dismissed.contains(AppHint.printedMushaf) ||
        asked != null ||
        pack.complete ||
        pack.active ||
        pack.installing) {
      reminder.drop();
      return;
    }
    final network = await ref.read(networkKindProvider)();
    if (!mounted) return;
    final manifest = await ref.read(svgManifestProvider(edition).future);
    // Something else came up meanwhile: the offer waits for the next page.
    if (!mounted || !_readerVisible) return;
    final l10n = context.l10n;
    final name = edition.name(l10n.localeName);
    final size = ref.read(digitsFormatterProvider)(
      megabytesOf(manifest.downloadBytes),
    );
    final standsIn = edition.matchesAppText;
    // A page that could not be had says more than the phone's connection,
    // which may be there with no internet behind it.
    final offline =
        network == NetworkKind.offline ||
        ref.read(printedReminderProvider) == PrintedReminderOccasion.outage;
    final body = standsIn
        ? l10n.printedReminderBody(name, size)
        : l10n.printedReminderBodyOther(name, size);
    unawaited(reminder.offered(offline: offline));
    var download = await showAppHint(
      context,
      ref,
      hint: AppHint.printedMushaf,
      again: true,
      icon: Icons.menu_book_rounded,
      title: l10n.printedReminderTitle,
      body: offline ? '$body\n\n${l10n.printedReminderNoInternet}' : body,
      emphasis: l10n.printedVsTyped,
      action: l10n.printedDownload,
    );
    if (!download) {
      if (!mounted || !_readerVisible) return;
      download = await AppWarningDialog.show(
        context: context,
        title: l10n.printedWarningTitle,
        message: standsIn
            ? l10n.printedWarningBody
            : l10n.printedWarningBodyOther,
        emphasis: l10n.printedVsTyped,
        actionLabel: l10n.printedDownload,
        dismissLabel: l10n.printedWarningContinue,
      );
    }
    if (download && mounted) await _download(edition);
  }

  /// Downloads the whole of [edition]. With text on screen, the printed pages
  /// come back now, or once they can be had.
  Future<void> _download(MushafEdition edition) async {
    await startPack(context, edition);
    if (!mounted) return;
    final page = ref.read(readingPositionProvider).value;
    final mode = ref.read(settingsProvider).value?.readerMode;
    if (page == null || mode != ReaderMode.text) return;
    final fallback = ref.read(printedFallbackProvider.notifier);
    if (!await fallback.backToPrinted(page)) {
      await fallback.printedWhenOnline();
    }
  }

  @override
  Widget build(BuildContext context) {
    // The page on screen comes first; a turn is another chance for an offer
    // that had to wait.
    final ready =
        ref.watch(readerPaintedProvider) &&
        ref.watch(readingPositionProvider).value != null;
    ref.watch(printedReminderProvider);
    // The offer waits behind a changed privacy policy.
    ref.watch(pendingPolicyProvider);
    if (ready && TickerMode.valuesOf(context).enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_check());
      });
    }
    return const SizedBox.shrink();
  }
}
