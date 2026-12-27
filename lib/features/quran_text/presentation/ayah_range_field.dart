import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_stepper.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../domain/ayah_range.dart';
import '../domain/ayah_texts.dart';
import 'ayah_range_picker.dart';

/// The ayahs chosen for something: which they are, one more or one less at
/// either end, and, when pressed, the text itself to choose them from.
///
/// At both ends + is an ayah more and − an ayah less.
class AyahRangeField extends ConsumerWidget {
  /// Creates the field showing [range] of [text].
  const AyahRangeField({
    super.key,
    required this.text,
    required this.range,
    required this.limit,
    required this.onChanged,
  });

  /// The reading's text.
  final AyahTexts text;

  /// The ayahs chosen now.
  final AyahRange range;

  /// The most ayahs that can be chosen.
  final int limit;

  /// Told the new choice.
  final ValueChanged<AyahRange> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final order = AyahOrder.of(text);
    final AyahRange(:start, :end) = range;
    final count = order.length(range);
    String surah(AyahRef ayah) =>
        text.metadata.surah(ayah.surah).nameIn(l10n.localeName);
    final title = switch (range) {
      _ when range.isSingle => '${surah(start)} ${digits(start.ayah)}',
      _ when start.surah == end.surah =>
        '${surah(start)} ${digits(start.ayah)}–${digits(end.ayah)}',
      _ =>
        '${surah(start)} ${digits(start.ayah)} – '
            '${surah(end)} ${digits(end.ayah)}',
    };
    final room = count < limit;
    final less = count > 1;
    final ends = [
      AppStepper(
        key: const ValueKey('rangeStart'),
        label: l10n.rangeStart,
        decreaseLabel: l10n.rangeStartLess,
        increaseLabel: l10n.rangeStartMore,
        onDecrease: less
            ? () => onChanged(AyahRange(order.step(start, 1), end))
            : null,
        onIncrease: room && order.indexOf(start) > 0
            ? () => onChanged(AyahRange(order.step(start, -1), end))
            : null,
      ),
      AppStepper(
        key: const ValueKey('rangeEnd'),
        label: l10n.rangeEnd,
        decreaseLabel: l10n.rangeEndLess,
        increaseLabel: l10n.rangeEndMore,
        onDecrease: less
            ? () => onChanged(AyahRange(start, order.step(end, -1)))
            : null,
        onIncrease: room && order.indexOf(end) < order.total - 1
            ? () => onChanged(AyahRange(start, order.step(end, 1)))
            : null,
      ),
    ];
    return AppCard(
      padding: const EdgeInsetsDirectional.all(AppTokens.spaceSmall),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTokens.spaceSmall,
        children: [
          Semantics(
            button: true,
            child: InkWell(
              key: const ValueKey('rangeOpen'),
              borderRadius: BorderRadius.circular(AppTokens.radiusField),
              onTap: () async {
                final chosen = await showAyahRangePicker(
                  context,
                  text: text,
                  initial: range,
                  limit: limit,
                );
                if (chosen != null) onChanged(chosen);
              },
              child: Padding(
                padding: const EdgeInsetsDirectional.all(AppTokens.spaceSmall),
                child: Row(
                  spacing: AppTokens.spaceMedium,
                  children: [
                    const AppIconBadge(Icons.menu_book_outlined),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: theme.textTheme.titleMedium),
                          Text(
                            '${l10n.selectionCount(count, digits(count))}'
                            ' · ${l10n.rangeOpen}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down_rounded),
                  ],
                ),
              ),
            ),
          ),
          LayoutBuilder(
            builder: (context, box) {
              final wide =
                  box.maxWidth >=
                  MediaQuery.textScalerOf(context)
                      .scale(AppTokens.rangeEndsWidth);
              return wide
                  ? Row(
                      spacing: AppTokens.spaceMedium,
                      children: [for (final end in ends) Expanded(child: end)],
                    )
                  : Column(spacing: AppTokens.spaceSmall, children: ends);
            },
          ),
        ],
      ),
    );
  }
}
