import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../domain/ayah_range.dart';
import '../domain/ayah_texts.dart';

/// Lets the person choose ayahs of [text] that follow one another, pressing
/// each in turn; pressing a chosen one leaves it out. Null when it was closed
/// without a choice.
Future<AyahRange?> showAyahRangePicker(
  BuildContext context, {
  required AyahTexts text,
  required AyahRange initial,
  required int limit,
}) => AppSheet.showFilling<AyahRange>(
  context: context,
  // The ayahs open in the middle of their surah, so they scroll by
  // themselves; the sheet is dragged by its title.
  builder: (_, _) =>
      AyahRangePicker(text: text, initial: initial, limit: limit),
);

/// The body of the sheet.
class AyahRangePicker extends ConsumerStatefulWidget {
  /// Creates the picker opening on [initial].
  const AyahRangePicker({
    super.key,
    required this.text,
    required this.initial,
    required this.limit,
  });

  /// The reading's text.
  final AyahTexts text;

  /// The ayahs chosen as it opens.
  final AyahRange initial;

  /// The most ayahs that can be chosen.
  final int limit;

  @override
  ConsumerState<AyahRangePicker> createState() => _AyahRangePickerState();
}

class _AyahRangePickerState extends ConsumerState<AyahRangePicker> {
  static const _top = ValueKey('top');

  late final AyahOrder _order = AyahOrder.of(widget.text);
  final ScrollController _scroll = ScrollController();
  late AyahRange _range = widget.initial;

  /// The ayah the list stands at when it is not scrolled.
  late AyahRef _at = widget.initial.start;

  /// Whether the person has chosen here: the ayah the sheet opened on alone
  /// is given up for another without a word.
  bool _chose = false;

  /// Whether the last press would have been more than allowed.
  bool _full = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _goTo(AyahRef ayah) {
    setState(() => _at = ayah);
    _scroll.jumpTo(0);
  }

  Future<void> _press(AyahRef ayah) async {
    final AyahRange(:start, :end) = _range;
    AyahRange? next;
    if (_range.contains(ayah)) {
      // One always stays chosen. In the middle, it and what follows go.
      if (!_range.isSingle) {
        next = ayah == start
            ? AyahRange(_order.step(start, 1), end)
            : AyahRange(start, _order.step(ayah, -1));
      }
    } else if (_order.indexOf(ayah) == _order.indexOf(start) - 1) {
      next = AyahRange(ayah, end);
    } else if (_order.indexOf(ayah) == _order.indexOf(end) + 1) {
      next = AyahRange(start, ayah);
    } else if (!_chose && _range.isSingle ||
        await _startOver(ayah) && mounted) {
      next = AyahRange.single(ayah);
    }
    if (!mounted) return;
    setState(() {
      _chose = true;
      _full = next != null && _order.length(next) > widget.limit;
      if (next != null && !_full) _range = next;
    });
  }

  /// Asks before an ayah away from the chosen ones takes their place: it may
  /// have been pressed by mistake.
  Future<bool> _startOver(AyahRef ayah) {
    final l10n = context.l10n;
    final digits = ref.read(digitsFormatterProvider);
    final name = widget.text.metadata.surah(ayah.surah).nameIn(l10n.localeName);
    return AppConfirmSheet.show(
      context: context,
      icon: Icons.format_list_numbered_rounded,
      title: l10n.rangeApartTitle,
      message: l10n.rangeApartBody(name, digits(ayah.ayah)),
      confirmLabel: l10n.rangeApartOnly(digits(ayah.ayah)),
      cancelLabel: l10n.rangeApartKeep,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final text = widget.text;
    final count = _order.length(_range);
    final last = _order.ayahCount(_at.surah);
    Widget tile(int ayah) {
      final here = AyahRef(_at.surah, ayah);
      return _AyahTile(
        key: ValueKey('pick-${here.surah}-$ayah'),
        words: '${text.display(here)} ${text.mark(here) ?? ''}'.trim(),
        number: digits(ayah),
        fontFamily: text.fontFamily,
        chosen: _range.contains(here),
        onTap: () => unawaited(_press(here)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetDragArea(
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppTokens.gutterCompact,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSheetTitle(
                  l10n.rangePickTitle,
                  icon: Icons.menu_book_outlined,
                  subtitle: _full
                      ? l10n.shareLimit(digits(widget.limit))
                      : l10n.rangePickHint,
                ),
                const SizedBox(height: AppTokens.spaceSmall),
                Row(
                  spacing: AppTokens.spaceSmall,
                  children: [
                    Expanded(
                      flex: 3,
                      child: AppSelectField<int>(
                        label: l10n.shareSurah,
                        options: [
                          for (final surah in text.metadata.surahs)
                            if (_order.ayahCount(surah.number) > 0)
                              AppSelectOption(
                                value: surah.number,
                                label:
                                    '${digits(surah.number)}. '
                                    '${surah.nameIn(l10n.localeName)}',
                              ),
                        ],
                        value: _at.surah,
                        onChanged: (surah) => _goTo(AyahRef(surah, 1)),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: AppSelectField<int>(
                        label: l10n.rangeGoTo,
                        options: [
                          for (var ayah = 1; ayah <= last; ayah++)
                            AppSelectOption(value: ayah, label: digits(ayah)),
                        ],
                        value: _at.ayah,
                        onChanged: (ayah) => _goTo(AyahRef(_at.surah, ayah)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.spaceSmall),
              ],
            ),
          ),
        ),
        Expanded(
          child: CustomScrollView(
            controller: _scroll,
            center: _top,
            slivers: [
              // Upwards from the ayah it opened at.
              SliverList.builder(
                itemCount: _at.ayah - 1,
                itemBuilder: (_, i) => tile(_at.ayah - 1 - i),
              ),
              SliverList.builder(
                key: _top,
                itemCount: last - _at.ayah + 1,
                itemBuilder: (_, i) => tile(_at.ayah + i),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppTokens.gutterCompact,
            AppTokens.spaceSmall,
            AppTokens.gutterCompact,
            MediaQuery.paddingOf(context).bottom + AppTokens.spaceMedium,
          ),
          child: FilledButton(
            key: const ValueKey('rangeDone'),
            onPressed: () => Navigator.of(context).pop(_range),
            child: Text(
              '${l10n.rangeDone} · '
              '${l10n.selectionCount(count, digits(count))}',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One ayah that can be pressed; the chosen ones run into each other.
class _AyahTile extends StatelessWidget {
  const _AyahTile({
    super.key,
    required this.words,
    required this.number,
    required this.fontFamily,
    required this.chosen,
    required this.onTap,
  });

  final String words;
  final String number;
  final String fontFamily;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: chosen,
        label: number,
        child: Material(
          color: chosen ? scheme.primaryContainer : Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppTokens.gutterCompact,
                vertical: AppTokens.spaceMedium,
              ),
              child: Text(
                words,
                textDirection: TextDirection.rtl,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontFamily: fontFamily,
                  // The Quran's fonts have one weight; another would be faked.
                  fontWeight: FontWeight.normal,
                  color: chosen ? scheme.onPrimaryContainer : scheme.onSurface,
                  height: AppTokens.quranLineHeight,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
