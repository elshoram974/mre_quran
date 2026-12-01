import '../../../core/widgets/app_snack_bar.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/quran_colors.dart';
import '../../../core/text/reading_runs.dart';
import '../../../core/widgets/app_late.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_reading_text.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../../settings/application/reading_font_scale_provider.dart';
import '../../settings/presentation/reading_text_pinch.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/application/tafsir_provider.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../../quran_text/domain/ayah_share_text.dart';
import '../../quran_text/domain/ayah_texts.dart';
import '../../quran_text/domain/tafsir.dart';
import '../domain/mushaf_edition.dart';
import '../../settings/application/digits_provider.dart';

/// Opens Al-Tafsir Al-Muyassar of [ayah] of [edition], with the ayah above
/// it in the reading's own script, and steps to the ayah before or after it.
/// An ayah of a reading that numbers it otherwise gets the tafsir of the
/// Hafs ayah(s) it is.
Future<void> showTafsir(
  BuildContext context,
  MushafEdition edition,
  AyahTexts text,
  AyahRef ayah,
) => AppSheet.showFilling<void>(
  context: context,
  builder: (_, scroll) =>
      TafsirSheet(edition: edition, text: text, initial: ayah, scroll: scroll),
);

/// The body of the tafsir sheet.
class TafsirSheet extends ConsumerStatefulWidget {
  /// Creates the sheet on [initial].
  const TafsirSheet({
    super.key,
    required this.edition,
    required this.text,
    required this.initial,
    required this.scroll,
  });

  /// The reading the ayah is from.
  final MushafEdition edition;

  /// That reading's text.
  final AyahTexts text;

  /// The ayah the sheet opens on.
  final AyahRef initial;

  /// The sheet's scroll controller, for the part that scrolls.
  final ScrollController scroll;

  @override
  ConsumerState<TafsirSheet> createState() => _TafsirSheetState();
}

class _TafsirSheetState extends ConsumerState<TafsirSheet> {
  late final AyahOrder _order = AyahOrder.of(widget.text);
  late AyahRef _ayah = widget.initial;
  late final PageController _pages = PageController(
    initialPage: _order.indexOf(_ayah),
  );

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _step(int by) {
    final page = _order.indexOf(_order.step(_ayah, by));
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: AppTokens.motionMedium,
        curve: Curves.easeOut,
      );
    }
  }

  /// The tafsir to paste: its words, the quoted Quran in the usual ornate
  /// brackets (the source writes them in the Mushaf font's own glyphs), and
  /// where it is from.
  String _copyText(List<({AyahRef hafs, Tafsir tafsir})> tafsir, String place) {
    final words = tafsir
        .map((entry) => entry.tafsir.plain)
        .join('\n')
        .replaceAll('ﵡ', '﴿')
        .replaceAll('ﵠ', '﴾');
    return AyahShareText.rightToLeft(
      '$words\n[${context.l10n.tafsirTitle} · $place]',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final tafsir = ref.watch(readingTafsirProvider((widget.edition, _ayah)));
    final place =
        '${widget.text.metadata.surah(_ayah.surah).arabicName} · '
        '${l10n.ayahNumber(digits(_ayah.ayah))}';
    final index = _order.indexOf(_ayah);
    final messenger = ScaffoldMessenger.maybeOf(context);
    // Two fingers change the size of the words, as in the adhkar, and by the
    // same setting: the tafsir is read the way the adhkar are.
    return ReadingTextPinch(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetDragArea(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppTokens.gutterCompact,
                0,
                AppTokens.spaceSmall,
                AppTokens.spaceSmall,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tafsirTitle,
                          style: theme.textTheme.titleLarge,
                        ),
                        Text(
                          place,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.previousAyah,
                    onPressed: index > 0 ? () => _step(-1) : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  IconButton(
                    tooltip: l10n.nextAyah,
                    onPressed: index < _order.total - 1 ? () => _step(1) : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pages,
              itemCount: _order.total,
              onPageChanged: (page) {
                setState(() => _ayah = _order.at(page));
              },
              itemBuilder: (context, page) {
                final ayah = _order.at(page);
                return Consumer(
                  builder: (context, ref, _) {
                    final tafsir = ref.watch(
                      readingTafsirProvider((widget.edition, ayah)),
                    );
                    return ListView(
                      key: ValueKey(ayah),
                      primary: false,
                      controller: page == _order.indexOf(_ayah)
                          ? widget.scroll
                          : null,
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        AppTokens.gutterCompact,
                        0,
                        AppTokens.gutterCompact,
                        AppTokens.gutterCompact,
                      ),
                      children: [
                        SheetAyahCard(text: widget.text, ayah: ayah),
                        const SizedBox(height: AppTokens.spaceLarge),
                        switch (tafsir) {
                          // Said plainly when the source has nothing for it.
                          AsyncValue(:final value?)
                              when value.every(
                                (entry) => entry.tafsir.plain.trim().isEmpty,
                              ) =>
                            AppNotice(
                              l10n.tafsirNone,
                              icon: Icons.info_outline,
                            ),
                          AsyncValue(:final value?) => Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final entry in value) ...[
                                // Said when the tafsir is of another number, as Hafs
                                // counts it.
                                if (value.length > 1 || entry.hafs != ayah)
                                  Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      bottom: AppTokens.spaceSmall,
                                    ),
                                    child: Semantics(
                                      header: true,
                                      child: Text(
                                        l10n.tafsirOfHafsAyah(
                                          digits(entry.hafs.ayah),
                                        ),
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              color: theme.colorScheme.primary,
                                            ),
                                      ),
                                    ),
                                  ),
                                _TafsirText(tafsir: entry.tafsir),
                                const SizedBox(height: AppTokens.spaceMedium),
                              ],
                            ],
                          ),
                          AsyncValue(hasError: true) => Text(
                            l10n.tafsirLoadError,
                          ),
                          _ => const AppLate(
                            child: Padding(
                              padding: EdgeInsetsDirectional.all(
                                AppTokens.gutterWide,
                              ),
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          ),
                        },
                        const SizedBox(height: AppTokens.spaceMedium),
                        Text(
                          l10n.tafsirCredit,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          AppSheetDragArea(
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppTokens.gutterCompact,
                AppTokens.spaceSmall,
                AppTokens.gutterCompact,
                MediaQuery.paddingOf(context).bottom + AppTokens.spaceMedium,
              ),
              child: OutlinedButton.icon(
                onPressed: tafsir.value == null
                    ? null
                    : () async {
                        await Clipboard.setData(
                          ClipboardData(text: _copyText(tafsir.value!, place)),
                        );
                        messenger?.showSnackBar(AppSnackBar(l10n.tafsirCopied));
                      },
                icon: const Icon(Icons.copy_outlined),
                label: Text(l10n.tafsirCopy),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// An ayah, whole, in its reading's script and with its number, set apart
/// above what explains it (its tafsir, its occasion of revelation). Quran
/// text, so on an opaque card on every platform; at the size chosen for the
/// adhkar, which two fingers change.
class SheetAyahCard extends ConsumerWidget {
  /// Creates the card of [ayah] of [text].
  const SheetAyahCard({super.key, required this.text, required this.ayah});

  /// The reading's text.
  final AyahTexts text;

  /// The ayah.
  final AyahRef ayah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = QuranColors.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    return AppSurfaceCard(
      padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: text.display(ayah)),
              TextSpan(
                text: switch (text.mark(ayah)) {
                  final String mark => ' $mark',
                  null => ' ﴿${digits(ayah.ayah)}﴾',
                },
                style: TextStyle(color: colors.ayahNumber),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: text.fontFamily,
            fontSize:
                AppTokens.sheetAyahFontSize *
                ref.watch(readingFontScaleProvider),
            height: AppTokens.evidenceLineHeight,
            color: colors.ink,
          ),
        ),
      ),
    );
  }
}

/// The tafsir's words, right to left, set as explanatory text is
/// (`AppReadingText`): the Quran it quotes in the Mushaf's script and the
/// accent colour, words it quotes «…» bold, the ayah's number «[256]» muted.
class _TafsirText extends ConsumerWidget {
  const _TafsirText({required this.tafsir});

  final Tafsir tafsir;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // The size the person chose for the words they read, as in the adhkar.
    final size = ref.watch(readingFontScaleProvider);
    final base = theme.textTheme.bodyLarge;
    final body = base?.copyWith(
      fontSize: (base.fontSize ?? 16) * size,
      height: AppTokens.evidenceLineHeight,
    );
    return Directionality(
      // The tafsir is Arabic in every app language.
      textDirection: TextDirection.rtl,
      child: AppReadingText.runs(
        [
          for (final part in tafsir.parts)
            if (part.quran)
              ReadingRun(part.text, ReadingMark.ayah)
            else
              // A tafsir opens with no term; it explains the ayah.
              ...readingRuns(part.text, term: false),
        ],
        style: body,
        // The Mushaf's own script sets the Quran apart already; its letters
        // are drawn at their own weight, never thickened.
        ayahStyle: const TextStyle(
          fontFamily: AppTokens.mushafFontFamily,
          fontWeight: FontWeight.normal,
        ),
        textAlign: TextAlign.justify,
      ),
    );
  }
}
