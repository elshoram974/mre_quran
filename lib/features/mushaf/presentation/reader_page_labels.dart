import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/reader_immersive_provider.dart';
import 'hizb_label.dart';
import 'reader_bar.dart';
import 'reader_navigation.dart';

/// What a printed Mushaf prints on its own page: the surah, the juz and the
/// hizb above the text, and the page number below it, with an arrow onward.
/// Every page carries them. They are part of the page, so they turn with it
/// and show on the sheet while it turns. While the floating bars show they
/// would lie under them, so they step aside.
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
    final digits = ref.watch(digitsFormatterProvider);
    final barsShown = !ref.watch(readerImmersiveProvider);
    final surah = metadata.surahAtPage(page);
    final juz = metadata.juzOfPage(page);
    final quarter = metadata.quarterOfPage(page);

    // These labels go with their page: turned, or given way to the printed
    // artwork, while the sheet is open, they are gone when the person
    // chooses. The choice is still followed.
    Future<void> goToPage() => askReaderPage(
      context,
      page: page,
      pageCount: metadata.pageCount,
      digits: digits,
    );

    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppTokens.motionReaderBars;
    Widget aside(Widget child) => IgnorePointer(
      ignoring: barsShown,
      child: AnimatedOpacity(
        opacity: barsShown ? 0 : 1,
        duration: duration,
        child: child,
      ),
    );

    return Stack(
      children: [
        PositionedDirectional(
          top: 0,
          start: 0,
          end: 0,
          child: aside(
            ReaderHeader(
              start: [
                ReaderChip(
                  label: surah.arabicName,
                  tooltip: l10n.quranIndex,
                  onPressed: () => openReaderRoute(
                    context,
                    ref,
                    AppRoute.quranIndex,
                    opening: IndexOpening.surah,
                  ),
                ),
                if (surah.number < metadata.surahs.length)
                  ReaderChip(
                    // The Mushaf turns right to left: onward is to the left.
                    icon: Icons.chevron_left_rounded,
                    tooltip: l10n.nextSurah,
                    onPressed: () => goToReaderPage(
                      ref,
                      metadata.surah(surah.number + 1).startPage,
                    ),
                  ),
              ],
              middle: const SizedBox.shrink(),
              end: [
                ReaderChip(
                  label: l10n.juzTitle(digits(juz.number)),
                  tooltip: l10n.quranIndex,
                  onPressed: () => openReaderRoute(
                    context,
                    ref,
                    AppRoute.quranIndex,
                    opening: IndexOpening.juz,
                  ),
                ),
                // Worded as the margin of the Mushaf marks it: the hizb, then
                // a quarter, half and three quarters of it.
                ReaderChip(
                  label: hizbQuarterLabel(l10n, quarter, digits),
                  tooltip: l10n.quranIndex,
                  onPressed: () => openReaderRoute(
                    context,
                    ref,
                    AppRoute.quranIndex,
                    opening: IndexOpening.hizb,
                  ),
                ),
              ],
            ),
          ),
        ),
        PositionedDirectional(
          bottom: 0,
          start: 0,
          end: 0,
          child: aside(
            ReaderFooter(
              children: [
                // Fixed sides: back to the right, onward to the left.
                if (page > 1 && !(spread && page.isEven))
                  ReaderChip(
                    icon: Icons.chevron_right_rounded,
                    tooltip: l10n.previousPage,
                    onPressed: () => goToReaderPage(ref, page - 1),
                  )
                else
                  const SizedBox(width: AppTokens.minTarget),
                ReaderChip(
                  label: digits(page),
                  tooltip: l10n.goToPage,
                  onPressed: goToPage,
                ),
                if (page < metadata.pageCount && !(spread && page.isOdd))
                  ReaderChip(
                    icon: Icons.chevron_left_rounded,
                    tooltip: l10n.nextPage,
                    onPressed: () => goToReaderPage(ref, page + 1),
                  )
                else
                  const SizedBox(width: AppTokens.minTarget),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
