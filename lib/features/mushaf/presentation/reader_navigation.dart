import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../quran_index/domain/reader_destination.dart';
import '../../quran_index/presentation/quran_index_page.dart';

export '../../quran_index/presentation/quran_index_page.dart' show IndexOpening;
import '../application/highlighted_ayah_provider.dart';
import '../application/reading_position_provider.dart';
import 'go_to_page_sheet.dart';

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
Future<void> askReaderPage(
  BuildContext context, {
  required int page,
  required int pageCount,
  required String Function(int) digits,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final chosen = await showGoToPage(
    context,
    page: page,
    pageCount: pageCount,
    digits: digits,
  );
  if (chosen != null) _goToPage(container, chosen);
}

Future<void> _go(ProviderContainer container, ReaderDestination chosen) async {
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
  ref.read(highlightedAyahProvider.notifier).clear();
  ref.read(readingPositionProvider.notifier).setPage(page);
}

void _goToPage(ProviderContainer container, int page) {
  container.read(highlightedAyahProvider.notifier).clear();
  container.read(readingPositionProvider.notifier).setPage(page);
}
