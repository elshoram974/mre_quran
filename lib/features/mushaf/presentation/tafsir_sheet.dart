import 'dart:async';

import '../../../core/widgets/app_snack_bar.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/links/link_opener.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/quran_colors.dart';
import '../../../core/text/reading_runs.dart';
import '../../../core/widgets/app_late.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_reading_text.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../../settings/application/reading_font_scale_provider.dart';
import '../../settings/application/settings_provider.dart';
import '../../settings/domain/app_settings.dart';
import '../../settings/presentation/reading_text_pinch.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/application/tafsir_books_provider.dart';
import '../../quran_text/application/tafsir_provider.dart';
import '../../quran_text/data/tafsir_book_store.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../../quran_text/domain/ayah_share_text.dart';
import '../../quran_text/domain/ayah_texts.dart';
import '../../quran_text/domain/tafsir.dart';
import '../../quran_text/domain/tafsir_book.dart';
import '../../settings/application/digits_provider.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Opens the tafsir of [ayah] of [edition], with the ayah above it in the
/// reading's own script, and steps to the ayah before or after it. A tab
/// picks the book: Al-Tafsir Al-Muyassar, which the app carries, or one of
/// the classical tafsirs, downloaded a surah at a time. An ayah of a reading
/// that numbers it otherwise gets the tafsir of the Hafs ayah(s) it is.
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

  /// The tafsir picked since the sheet opened; until then, the one kept in
  /// the settings.
  String? _chosen;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _choose(String book) {
    setState(() => _chosen = book);
    // Read from its start.
    if (widget.scroll.positions.length == 1) widget.scroll.jumpTo(0);
    final settings = ref.read(settingsProvider).value;
    if (settings == null) return;
    unawaited(
      ref
          .read(settingsProvider.notifier)
          .save(settings.copyWith(tafsirBook: book)),
    );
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
  /// brackets (Al-Muyassar writes them in the Mushaf font's own glyphs), and
  /// where it is from.
  String _copyText(Iterable<String> passages, String book, String place) {
    final words = passages.join('\n').replaceAll('ﵡ', '﴿').replaceAll('ﵠ', '﴾');
    return AyahShareText.rightToLeft('$words\n[$book · $place]');
  }

  /// What copying the tafsir on screen puts on the clipboard; null while it
  /// has nothing to copy.
  String? _copyOf(TafsirBook? book, String place) {
    if (book == null) {
      final tafsir = ref.watch(readingTafsirProvider((widget.edition, _ayah)));
      final entries = tafsir.value;
      if (entries == null) return null;
      return _copyText(
        entries.map((entry) => entry.tafsir.plain),
        context.l10n.tafsirTitle,
        place,
      );
    }
    final hafs = ref.watch(hafsAyahsProvider((widget.edition, _ayah))).value;
    if (hafs == null) return null;
    final surah = ref.watch(tafsirSurahProvider((book, _ayah.surah))).value;
    if (surah == null) return null;
    final passages = {
      for (final ayah in hafs)
        if (surah.passageOf(ayah.ayah) case final passage?) passage.text,
    };
    if (passages.isEmpty) return null;
    return _copyText(
      passages.map((text) => Tafsir.parse(text).plain),
      '${book.title}، ${_nameOf(context.l10n, book)}',
      place,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final books = ref.watch(tafsirBooksProvider).value ?? const [];
    final chosen =
        _chosen ??
        ref.watch(
          settingsProvider.select((settings) => settings.value?.tafsirBook),
        );
    final book = books.where((book) => book.id == chosen).firstOrNull;
    final place =
        '${widget.text.metadata.surah(_ayah.surah).arabicName} · '
        '${l10n.ayahNumber(digits(_ayah.ayah))}';
    final index = _order.indexOf(_ayah);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final copy = _copyOf(book, place);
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
                          l10n.tafsirAction,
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
          if (books.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppTokens.gutterCompact,
                0,
                AppTokens.gutterCompact,
                AppTokens.spaceSmall,
              ),
              child: AppSegmentedControl<String>(
                segments: {
                  AppSettings.muyassarTafsir: l10n.tafsirNameMuyassar,
                  for (final book in books) book.id: _nameOf(l10n, book),
                },
                value: book?.id ?? AppSettings.muyassarTafsir,
                onChanged: _choose,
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
                  builder: (context, ref, _) => ListView(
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
                      // Each paragraph a child of the list, so a long
                      // passage is laid out only as it is scrolled to.
                      if (book == null)
                        ..._muyassar(context, ref, ayah)
                      else
                        ..._classical(context, ref, book, ayah),
                    ],
                  ),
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
                onPressed: copy == null
                    ? null
                    : () async {
                        await Clipboard.setData(ClipboardData(text: copy));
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

  /// Al-Muyassar's words on [ayah], and its credit.
  List<Widget> _muyassar(BuildContext context, WidgetRef ref, AyahRef ayah) {
    final l10n = context.l10n;
    final tafsir = ref.watch(readingTafsirProvider((widget.edition, ayah)));
    return [
      ...switch (tafsir) {
        // Said plainly when the source has nothing for it.
        AsyncValue(:final value?)
            when value.every((entry) => entry.tafsir.plain.trim().isEmpty) =>
          [AppNotice(l10n.tafsirNone, icon: Icons.info_outline)],
        AsyncValue(:final value?) => [
          for (final entry in value) ...[
            // Said when the tafsir is of another number, as Hafs counts it.
            if (value.length > 1 || entry.hafs != ayah)
              _Heading(
                l10n.tafsirOfHafsAyah(
                  ref.watch(digitsFormatterProvider)(entry.hafs.ayah),
                ),
              ),
            _TafsirText(tafsir: entry.tafsir),
            const SizedBox(height: AppTokens.spaceMedium),
          ],
        ],
        AsyncValue(hasError: true) => [Text(l10n.tafsirLoadError)],
        _ => const [_Waiting()],
      },
      const SizedBox(height: AppTokens.spaceMedium),
      _Credit(l10n.tafsirCredit),
    ];
  }

  /// [book]'s passage(s) on [ayah], downloading its surah when needed, and
  /// its credit.
  List<Widget> _classical(
    BuildContext context,
    WidgetRef ref,
    TafsirBook book,
    AyahRef ayah,
  ) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final hafs = ref.watch(hafsAyahsProvider((widget.edition, ayah)));
    final key = (book, ayah.surah);
    final surah = ref.watch(tafsirSurahProvider(key));
    final List<Widget> words;
    if (hafs.value case final ayahs? when surah.hasValue) {
      final shown = <String>{};
      words = [
        for (final number in ayahs)
          if (surah.requireValue.passageOf(number.ayah) case final passage?
              // Once, when it explains both.
              when shown.add(passage.text)) ...[
            if (ayahs.length > 1 || number != ayah)
              _Heading(l10n.tafsirOfHafsAyah(digits(number.ayah))),
            if (passage.first != passage.last)
              _Heading(
                l10n.tafsirSharedAyahs(
                  digits(passage.first),
                  digits(passage.last),
                ),
              ),
            for (final paragraph in passage.text.split('\n'))
              if (paragraph.trim().isNotEmpty) ...[
                _TafsirText(
                  tafsir: Tafsir.parse(paragraph),
                  // The books quote in the usual Arabic letters, which the
                  // Mushaf's own font does not draw.
                  quranFont: AppTokens.quranFontFamily,
                ),
                const SizedBox(height: AppTokens.spaceSmall),
              ],
          ],
      ];
      if (words.isEmpty) {
        words.add(AppNotice(l10n.tafsirNone, icon: Icons.info_outline));
      }
    } else if (surah.isLoading) {
      words = [_Waiting(message: l10n.tafsirDownloading)];
    } else if (surah.error case final error?) {
      words = [
        AppNotice(
          error is TafsirDownloadException && error.unreachable
              ? l10n.tafsirOffline
              : l10n.tafsirDownloadFailed,
          important: true,
          action: FilledButton.tonalIcon(
            onPressed: () => ref.invalidate(tafsirSurahProvider(key)),
            icon: const Icon(Icons.refresh_rounded),
            label: Text(l10n.retry),
          ),
        ),
      ];
    } else {
      words = const [_Waiting()];
    }
    return [
      ...words,
      const SizedBox(height: AppTokens.spaceMedium),
      _Credit(
        l10n.tafsirBookCredit(
          book.title,
          book.author,
          book.edition,
          book.version,
        ),
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: () => openLinkOrSay(context, ref, AppConfig.quranpedia),
          icon: const Icon(Icons.open_in_new_rounded),
          label: Text(l10n.tafsirOpenSource),
        ),
      ),
    ];
  }
}

/// A book's short name, as its tab says it.
String _nameOf(AppLocalizations l10n, TafsirBook book) => switch (book.id) {
  'tabari' => l10n.tafsirNameTabari,
  'ibn_kathir' => l10n.tafsirNameIbnKathir,
  'baghawi' => l10n.tafsirNameBaghawi,
  'qurtubi' => l10n.tafsirNameQurtubi,
  'jalalayn' => l10n.tafsirNameJalalayn,
  _ => book.title,
};

/// What the words under it are about.
class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppTokens.spaceSmall),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

/// Where the words above are from.
class _Credit extends StatelessWidget {
  const _Credit(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// The tafsir is on its way. Shown late, so words read from the device do
/// not flash it.
class _Waiting extends StatelessWidget {
  const _Waiting({this.message});

  /// What is being waited for.
  final String? message;

  @override
  Widget build(BuildContext context) => AppLate(
    child: Padding(
      padding: const EdgeInsetsDirectional.all(AppTokens.gutterWide),
      child: Column(
        children: [
          const CircularProgressIndicator(),
          if (message case final message?) ...[
            const SizedBox(height: AppTokens.spaceMedium),
            Text(message, textAlign: TextAlign.center),
          ],
        ],
      ),
    ),
  );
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
/// (`AppReadingText`): the Quran it quotes in a Quran font and the accent
/// colour, words it quotes «…» bold, the ayah's number «[256]» muted.
class _TafsirText extends ConsumerWidget {
  const _TafsirText({
    required this.tafsir,
    this.quranFont = AppTokens.mushafFontFamily,
  });

  final Tafsir tafsir;

  /// The font the quoted Quran is set in: the Mushaf's, for Al-Muyassar's
  /// glyphs.
  final String quranFont;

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
        // The Quran's script sets it apart already; its letters are drawn at
        // their own weight, never thickened.
        ayahStyle: TextStyle(
          fontFamily: quranFont,
          fontWeight: FontWeight.normal,
        ),
        textAlign: TextAlign.justify,
      ),
    );
  }
}
