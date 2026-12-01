import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/quran_colors.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/application/settings_provider.dart';
import '../../settings/domain/app_settings.dart';
import '../application/reader_immersive_provider.dart';
import 'hizb_label.dart';
import 'mushaf_page_furniture.dart';
import 'reader_navigation.dart';

/// What a printed Mushaf prints on its own page, on every page: the surah,
/// the hizb and the juz above the text, and the page number below it, with
/// a step to the pages either side. They are part of the page, so they turn
/// with it and show on the sheet while it turns, and they stay while the
/// page is read. While the floating bars show they would lie under them, so
/// they step aside.
class ReaderPageLabels extends ConsumerWidget {
  /// Creates the labels of [page].
  const ReaderPageLabels({
    super.key,
    required this.metadata,
    required this.page,
    this.spread = false,
  });

  /// Quran structure, for the surah, juz and hizb of the page.
  final QuranMetadata metadata;

  /// Page number, 1–604.
  final int page;

  /// Whether this page faces another. The arrows then stay on the outer edges
  /// only: an odd page sits on the right and keeps "back", an even page sits
  /// on the left and keeps "onward". The arrow in the middle of the book
  /// would only point at the other page.
  final bool spread;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final digits = ref.watch(digitsFormatterProvider);
    final style = mushafLabelStyle(QuranColors.of(context));
    final surah = metadata.surahAtPage(page);
    final juz = metadata.juzOfPage(page);
    final quarter = metadata.quarterOfPage(page);
    // A quarter begins on this page when the page is named by another
    // quarter than the page before.
    final begins =
        page == 1 || metadata.quarterOfPage(page - 1).rub != quarter.rub;

    // These labels go with their page: turned, or given way to the printed
    // artwork, while the sheet is open, they are gone when the person
    // chooses. The choice is still followed.
    Future<void> goToPage() => askReaderPage(
      context,
      page: page,
      pageCount: metadata.pageCount,
      digits: digits,
    );
    VoidCallback index(IndexOpening opening) =>
        () => openReaderRoute(
          context,
          ref,
          AppRoute.quranIndex,
          opening: opening,
        );
    Widget arrow(IconData icon, String tooltip, int target) => MushafPageLabel(
      icon: icon,
      label: tooltip,
      tooltip: tooltip,
      onPressed: () => goToReaderPage(ref, target),
    );

    final name = surah.nameIn(language);
    return Column(
      children: [
        _Aside(
          child: MushafPageHeader(
            surah: MushafHeaderItem(
              wordings: [l10n.surahTitle(name), name],
              primary: true,
              tooltip: l10n.quranIndex,
              onPressed: index(IndexOpening.surah),
            ),
            // Worded as the margin of the Mushaf marks it: the hizb, then a
            // quarter, half and three quarters of it.
            hizb: MushafHeaderItem(
              wordings: [
                hizbQuarterLabel(l10n, quarter, digits),
                hizbQuarterLabel(l10n, quarter, digits, short: true),
              ],
              tooltip: l10n.quranIndex,
              onPressed: index(IndexOpening.hizb),
              marked: begins,
            ),
            juz: MushafHeaderItem(
              wordings: [l10n.juzTitle(digits(juz.number))],
              tooltip: l10n.quranIndex,
              onPressed: index(IndexOpening.juz),
            ),
          ),
        ),
        const Spacer(),
        _Aside(
          child: MushafPageFooter(
            plaque: ref.watch(
              settingsProvider.select(
                (settings) =>
                    settings.value?.surahFrame ?? SurahFrameStyle.cartouche,
              ),
            ),
            // Fixed sides: back to the right, onward to the left.
            back: page > 1 && !(spread && page.isEven)
                ? arrow(
                    Icons.chevron_right_rounded,
                    l10n.previousPage,
                    page - 1,
                  )
                : null,
            number: MushafPageLabel(
              text: TextSpan(text: digits(page), style: style),
              label: digits(page),
              tooltip: l10n.goToPage,
              onPressed: goToPage,
            ),
            onward: page < metadata.pageCount && !(spread && page.isOdd)
                ? arrow(Icons.chevron_left_rounded, l10n.nextPage, page + 1)
                : null,
          ),
        ),
      ],
    );
  }
}

/// Steps [child] aside while the reader's floating bars show, which lie
/// over it: it fades out and takes no touches. Only this follows the bars,
/// so their coming and going builds nothing of the page.
class _Aside extends ConsumerWidget {
  const _Aside({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final barsShown = !ref.watch(readerImmersiveProvider);
    return IgnorePointer(
      ignoring: barsShown,
      child: AnimatedOpacity(
        opacity: barsShown ? 0 : 1,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppTokens.motionReaderBars,
        child: child,
      ),
    );
  }
}
