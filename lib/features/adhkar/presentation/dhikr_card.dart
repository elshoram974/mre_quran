import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/app_late.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../../../core/widgets/app_tag.dart';
import '../../quran_text/application/quran_text_providers.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/application/reading_font_scale_provider.dart';
import '../application/adhkar_providers.dart';
import '../application/dua_addressee_provider.dart';
import '../application/passage_text.dart';
import '../domain/adhkar_collection.dart';
import '../../prayer/application/prayer_provider.dart';
import '../../prayer/domain/prayer_times.dart';
import '../domain/adhkar_layout.dart';
import '../domain/dhikr.dart';
import 'dhikr_counter.dart';
import 'evidence_sheet.dart';
import 'favorite_button.dart';

/// One dhikr: its words, how many times to say it, a way to read the
/// evidence, and, unless it is shown elsewhere, a big tap-to-count button.
class DhikrCard extends ConsumerWidget {
  /// Creates the card for [dhikr], the [number]th of [collection].
  const DhikrCard({
    super.key,
    required this.collection,
    required this.dhikr,
    required this.number,
    required this.onCount,
    required this.onUndo,
    required this.onReset,
    this.showCounter = true,
  });

  /// Whether the card holds its own counter. A screen that pins the counter
  /// somewhere else, clear of the scrolling words, turns this off.
  final bool showCounter;

  /// The collection it belongs to.
  final AdhkarCollection collection;

  /// The dhikr shown.
  final Dhikr dhikr;

  /// Position in the collection, starting at 1.
  final int number;

  /// Called when the person taps the counter.
  final VoidCallback onCount;

  /// Called when the person takes back one repeat.
  final VoidCallback onUndo;

  /// Called to reset this dhikr's count.
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final count = ref.watch(dhikrCountProvider((collection, dhikr)));
    final done = count >= dhikr.repeat;
    // The size the person chose for the adhkar's text.
    final size = ref.watch(readingFontScaleProvider);

    // Opaque on every platform: the words may be Quran text, never on glass.
    return RepaintBoundary(
      child: AppSurfaceCard(
        highlighted: done,
        padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // A Wrap so the evidence button drops to its own line when large
            // text leaves no room beside the repeat label.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppTokens.spaceSmall,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIconBadge.text(digits(number), emphasized: done),
                    if (dhikr.onlyAfter.isNotEmpty) ...[
                      const SizedBox(width: AppTokens.spaceSmall),
                      _OnlyAfterChip(prayers: dhikr.onlyAfter),
                    ],
                    if (dhikr.repeatLabel.isNotEmpty) ...[
                      const SizedBox(width: AppTokens.spaceSnug),
                      Flexible(
                        child: Directionality(
                          textDirection: TextDirection.rtl,
                          child: Text(
                            dhikr.repeatLabel,
                            style: theme.textTheme.labelLarge
                                ?.scaledBy(size)
                                .copyWith(color: scheme.primary),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // A dua may have no evidence; the button is left out, not
                    // opened on an empty sheet.
                    if (dhikr.hasEvidence)
                      Flexible(
                        child: TextButton.icon(
                          onPressed: () => EvidenceSheet.show(context, dhikr),
                          icon: const Icon(
                            Icons.menu_book_outlined,
                            size: AppTokens.iconInButton,
                          ),
                          label: Text(l10n.adhkarEvidence),
                        ),
                      ),
                    FavoriteButton.dhikr(collection, dhikr),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceSmall),
            if (dhikr.label != null) ...[
              // Arabic like the words it introduces, whatever the interface.
              Directionality(
                textDirection: TextDirection.rtl,
                child: Text(
                  dhikr.label!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall
                      ?.scaledBy(size)
                      .copyWith(color: scheme.primary),
                ),
              ),
              const SizedBox(height: AppTokens.spaceSmall),
            ],
            if (dhikr.hasFeminine) ...[
              const _AddresseeChoice(),
              const SizedBox(height: AppTokens.spaceSmall),
            ],
            _DhikrWords(collection: collection, dhikr: dhikr, done: done),
            if (showCounter) ...[
              const SizedBox(height: AppTokens.cardPadding),
              DhikrCounter(
                collection: collection,
                dhikr: dhikr,
                onCount: onCount,
                onUndo: onUndo,
                onReset: onReset,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A text style at [factor] of its size: the adhkar's text follows the size the
/// person chose.
extension AdhkarTextSize on TextStyle {
  /// This style with its size multiplied by [factor].
  TextStyle scaledBy(double factor) =>
      copyWith(fontSize: (fontSize ?? 14) * factor);
}

/// Masculine or feminine, for a dua said for another person: the words change
/// at once, and every such dua follows the same choice.
class _AddresseeChoice extends ConsumerWidget {
  const _AddresseeChoice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return AppSegmentedControl<DuaAddressee>(
      segments: {
        DuaAddressee.man: l10n.adhkarForMan,
        DuaAddressee.woman: l10n.adhkarForWoman,
      },
      value: ref.watch(duaAddresseeProvider),
      onChanged: ref.read(duaAddresseeProvider.notifier).choose,
    );
  }
}

/// The Quran a dhikr recites, laid out as the Mushaf lays it out: the
/// isti'adha and the basmala each centred on a line of their own, the ayahs
/// stretched to the full line, each ending in its numbered ornament in the
/// accent colour; and when it recites several surahs, each under its own name
/// between two rules, so they read as the separate surahs they are.
class _Recitation extends StatelessWidget {
  const _Recitation({required this.parts, required this.style});

  final List<PassagePart> parts;

  /// The style of the words, at the size the person chose.
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mark = style.copyWith(color: scheme.primary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, part) in parts.indexed)
          switch (part) {
            PassageFormula(:final text) => Text(
              text,
              textAlign: TextAlign.center,
              style: style,
            ),
            PassageSurahTitle(:final title) => Padding(
              padding: EdgeInsetsDirectional.only(
                top: index == 0 ? 0 : AppTokens.spaceLarge,
                bottom: AppTokens.spaceSmall,
              ),
              child: _SurahTitle(title: title, style: style),
            ),
            PassageAyahs(:final ayahs) => Text.rich(
              TextSpan(
                children: [
                  for (final (i, ayah) in ayahs.indexed) ...[
                    TextSpan(text: ayah.words),
                    // The number is tied to the last word, never alone at
                    // the start of a line.
                    TextSpan(text: '\u00A0${ayah.mark}', style: mark),
                    if (i < ayahs.length - 1) const TextSpan(text: ' '),
                  ],
                ],
              ),
              textAlign: TextAlign.justify,
              style: style,
            ),
          },
      ],
    );
  }
}

/// "سورة الإخلاص" between two thin rules, heading a surah's ayahs.
class _SurahTitle extends StatelessWidget {
  const _SurahTitle({required this.title, required this.style});

  final String title;

  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          Expanded(child: Divider(color: scheme.outlineVariant)),
          // The name takes the room it needs and the rules what is left;
          // when large text leaves no room for them, the name wraps instead
          // of running off the card.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppTokens.spaceSnug,
              ),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: style.copyWith(
                  color: scheme.primary,
                  fontSize:
                      (style.fontSize ?? AppTokens.adhkarFontSize) *
                      AppTokens.surahTitleScale,
                ),
              ),
            ),
          ),
          Expanded(child: Divider(color: scheme.outlineVariant)),
        ],
      ),
    );
  }
}

/// "After Fajr and Maghrib only": for a dhikr said after some prayers only.
class _OnlyAfterChip extends StatelessWidget {
  const _OnlyAfterChip({required this.prayers});

  final Set<String> prayers;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final names = [
      for (final prayer in DailyPrayer.values)
        if (prayers.contains(prayer.name)) prayerName(l10n, prayer),
    ];
    final joined = names.length < 2
        ? names.join()
        : l10n.adhkarAnd(
            names.sublist(0, names.length - 1).join(l10n.listSeparator),
            names.last,
          );
    return Flexible(child: AppTag(l10n.adhkarOnlyAfter(joined)));
  }
}

/// The words of a dhikr. A Quran dhikr shows a placeholder if the verified
/// text is slow to load, and a retry when it cannot.
class _DhikrWords extends ConsumerWidget {
  const _DhikrWords({
    required this.collection,
    required this.dhikr,
    required this.done,
  });

  final AdhkarCollection collection;
  final Dhikr dhikr;
  final bool done;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return ref
        .watch(dhikrTextProvider(dhikr))
        .when(
          // The verified text is on the phone and comes in a moment; the
          // placeholder only shows if it does not, so it never flashes.
          loading: () => const AppLate(
            child: AppShimmer(
              child: Column(
                children: [
                  SkeletonBox(height: 22),
                  SizedBox(height: AppTokens.spaceSnug),
                  SkeletonBox(height: 22),
                  SizedBox(height: AppTokens.spaceSnug),
                  SkeletonBox(height: 22),
                ],
              ),
            ),
          ),
          error: (_, _) => TextButton.icon(
            onPressed: () => ref.invalidate(quranTextDataProvider),
            icon: const Icon(Icons.refresh),
            label: Text(context.l10n.retry),
          ),
          // The words are Arabic whatever the interface language is.
          data: (words) {
            final style = TextStyle(
              fontFamily: words.fontFamily,
              // The size the person pinched the adhkar to.
              fontSize:
                  AppTokens.adhkarFontSize *
                  ref.watch(readingFontScaleProvider),
              height: AppTokens.adhkarLineHeight,
              color: scheme.onSurface.withValues(alpha: done ? 0.7 : 1),
            );
            final passage = words.passage;
            return Directionality(
              textDirection: TextDirection.rtl,
              child: passage == null
                  ? Text(
                      layoutAdhkarText(words.text),
                      textAlign: TextAlign.center,
                      style: style,
                    )
                  : _Recitation(parts: passage, style: style),
            );
          },
        );
  }
}
