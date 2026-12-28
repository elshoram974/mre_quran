import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../quran_index/domain/reader_destination.dart';
import '../../quran_index/presentation/quran_index_page.dart';

export '../../quran_index/presentation/quran_index_page.dart' show IndexOpening;
import '../../settings/application/settings_provider.dart';
import '../../settings/domain/app_settings.dart';
import '../application/highlighted_ayah_provider.dart';
import '../application/reading_position_provider.dart';
import '../application/recitation_follow.dart';
import '../application/svg_page_providers.dart';
import 'go_to_page_sheet.dart';
import 'saved_pages_panel.dart';

/// Opens the index or search over the reader and, when the person picks a
/// place, goes there and highlights the ayah if one was chosen. The index
/// marks the surah, juz and hizb being read, and opens where [opening] says:
/// at the surah from the surah's name, at the juz from the juz's, at the hizb
/// from the hizb's.
///
/// The place is gone to even when the widget that asked is no longer there
/// by then: the labels of a page that turned, or of the text that gave way
/// to the printed page while the index was open.
Future<void> openReaderRoute(
  BuildContext context,
  WidgetRef ref,
  AppRoute route, {
  IndexOpening opening = IndexOpening.top,
}) async {
  final page = ref.read(readingPositionProvider).value;
  // Held before the wait, as [ref] goes with its widget.
  final container = ProviderScope.containerOf(context, listen: false);
  final chosen = route == AppRoute.quranIndex
      // The index rises all the way, under the status bar, from the surah's
      // name: it is a long list, read better whole.
      ? await AppSheet.showFilling<ReaderDestination>(
          context: context,
          initialSize: 1,
          builder: (_, scroll) => QuranIndexPage(
            sheetScroll: scroll,
            readerPage: page,
            opening: opening,
          ),
        )
      : await context.push<ReaderDestination>(route.path);
  if (chosen == null) return;
  await _go(container, chosen);
}

/// Opens the index on the bookmarks, over the reader, and goes where the
/// person picks, even when the widget that asked is gone by then.
Future<void> openReaderBookmarks(BuildContext context, WidgetRef ref) async {
  final page = ref.read(readingPositionProvider).value;
  final container = ProviderScope.containerOf(context, listen: false);
  final chosen = await AppSheet.showFilling<ReaderDestination>(
    context: context,
    initialSize: 1,
    builder: (_, scroll) => QuranIndexPage(
      sheetScroll: scroll,
      openOnBookmarks: true,
      readerPage: page,
    ),
  );
  if (chosen == null) return;
  await _go(container, chosen);
}

/// Asks for a page number over the reader, starting at [page], and goes to
/// the page chosen, even when the widget that asked is gone by then (see
/// [openReaderRoute]).
///
/// Where the reader shows printed pages, or would but for the internet, the
/// sheet also lists the pages of the reading saved on the phone, which open
/// without it (see [SavedPagesPanel]). It opens on them when [startOnSaved],
/// and when the reader shows text because it is offline: those pages are
/// the printed ones it can show, and choosing one shows it printed.
Future<void> askReaderPage(
  BuildContext context, {
  required int page,
  required int pageCount,
  required String Function(int) digits,
  bool startOnSaved = false,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  // Read already wherever the reader is; waited for only when it is not.
  final settings =
      container.read(settingsProvider).value ??
      await container
          .read(settingsProvider.future)
          .catchError((Object _) => const AppSettings());
  if (!context.mounted) return;
  final offlineText = _offlineText(settings);
  final printed = settings.readerMode == ReaderMode.printed || offlineText;
  final edition = container.read(printedEditionProvider);
  var fromSaved = false;
  final chosen = await showGoToPage(
    context,
    page: page,
    pageCount: pageCount,
    digits: digits,
    savedPages: printed
        ? (context, go) => SavedPagesPanel(
            edition: edition,
            page: page,
            onGo: (target) {
              fromSaved = true;
              go(target);
            },
          )
        : null,
    startOnSaved: startOnSaved || offlineText,
  );
  if (chosen == null) return;
  _goToPage(container, chosen);
  // On the page first, so the printed reader never opens on one it cannot
  // show; turning on to such a page brings the text back, as before.
  if (fromSaved && _offlineText(container.read(settingsProvider).value)) {
    await container
        .read(settingsProvider.notifier)
        .chooseReaderMode(ReaderMode.printed);
  }
}

/// Whether the reader shows text only because the printed pages could not
/// be had without the internet.
bool _offlineText(AppSettings? settings) =>
    settings != null &&
    settings.textUntilOnline &&
    settings.readerMode == ReaderMode.text;

Future<void> _go(ProviderContainer container, ReaderDestination chosen) async {
  container.read(readerDetachedProvider.notifier).turnedByHand();
  final highlight = container.read(highlightedAyahProvider.notifier);
  if (chosen.ayah == null) {
    highlight.clear();
  } else {
    highlight.show(chosen.ayah!);
  }
  await container.read(readingPositionProvider.notifier).setPage(chosen.page);
}

/// Goes to [page] and clears the ayah highlight.
void goToReaderPage(WidgetRef ref, int page) {
  ref.read(readerDetachedProvider.notifier).turnedByHand();
  ref.read(highlightedAyahProvider.notifier).clear();
  ref.read(readingPositionProvider.notifier).setPage(page);
}

void _goToPage(ProviderContainer container, int page) {
  container.read(readerDetachedProvider.notifier).turnedByHand();
  container.read(highlightedAyahProvider.notifier).clear();
  container.read(readingPositionProvider.notifier).setPage(page);
}
