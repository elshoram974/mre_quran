import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/digits_provider.dart';
import '../domain/prayer_guide.dart';
import '../../../app/router.dart';

/// The prayers side by side: rak'at, recitation, and the Sunnahs before and
/// after. A row opens the prayer's topic.
///
/// A table when there is room for it at the person's text size; otherwise a
/// card per prayer, so large text never squeezes the columns.
class PrayerComparisonTable extends StatelessWidget {
  /// Creates the comparison of [comparison]'s rows.
  const PrayerComparisonTable({super.key, required this.comparison});

  /// What to show.
  final PrayerComparison comparison;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(1);
      final roomy =
          constraints.maxWidth / scale >= AppTokens.comparisonTableMinWidth;
      return roomy
          ? _Table(rows: comparison.rows)
          : _Cards(rows: comparison.rows);
    },
  );
}

String _prayerName(AppLocalizations l10n, GuidePrayer prayer) =>
    switch (prayer) {
      GuidePrayer.fajr => l10n.prayerFajr,
      GuidePrayer.dhuhr => l10n.prayerDhuhr,
      GuidePrayer.asr => l10n.prayerAsr,
      GuidePrayer.maghrib => l10n.prayerMaghrib,
      GuidePrayer.isha => l10n.prayerIsha,
      GuidePrayer.jumuah => l10n.prayerJumuah,
    };

String _recitation(AppLocalizations l10n, PrayerRecitation recitation) =>
    switch (recitation) {
      PrayerRecitation.aloud => l10n.prayerGuideAloud,
      PrayerRecitation.silent => l10n.prayerGuideSilent,
      PrayerRecitation.aloudFirstTwo => l10n.prayerGuideAloudFirstTwo,
    };

String _count(
  AppLocalizations l10n,
  String Function(int) digits,
  SunnahCount sunnah,
) => sunnah.counts.length == 1
    ? digits(sunnah.counts.first)
    : l10n.prayerGuideCountOr(
        digits(sunnah.counts[0]),
        digits(sunnah.counts[1]),
      );

String _kind(AppLocalizations l10n, SunnahKind kind) => switch (kind) {
  SunnahKind.confirmed => l10n.prayerGuideConfirmed,
  SunnahKind.optional => l10n.prayerGuideOptional,
};

/// The Sunnahs of one side of a prayer: each count over its kind, or a dash
/// that screen readers call "None".
class _SunnahCell extends ConsumerWidget {
  const _SunnahCell({required this.sunnah});

  final List<SunnahCount> sunnah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    if (sunnah.isEmpty) {
      return Semantics(
        label: l10n.prayerGuideNone,
        child: ExcludeSemantics(
          child: Text('—', style: theme.textTheme.bodyLarge),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final item in sunnah)
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _count(l10n, digits, item),
                  style: theme.textTheme.titleSmall,
                ),
                Text(
                  _kind(l10n, item.kind),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: item.kind == SunnahKind.confirmed
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Table extends ConsumerWidget {
  const _Table({required this.rows});

  final List<ComparisonRow> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final digits = ref.watch(digitsFormatterProvider);
    const padding = EdgeInsetsDirectional.symmetric(
      horizontal: AppTokens.spaceSmall,
      vertical: AppTokens.spaceMedium,
    );
    Widget header(String text) => Padding(
      padding: padding,
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: theme.textTheme.labelLarge?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
    return AppCard(
      padding: EdgeInsetsDirectional.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        // The rows' ripple is drawn here, inside the card.
        child: Material(
          type: MaterialType.transparency,
          child: Table(
            columnWidths: const {
              0: FlexColumnWidth(1.2),
              1: FlexColumnWidth(0.9),
              2: FlexColumnWidth(1.3),
              3: FlexColumnWidth(1.2),
              4: FlexColumnWidth(1.2),
            },
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            border: TableBorder(
              horizontalInside: BorderSide(color: scheme.outlineVariant),
            ),
            children: [
              TableRow(
                decoration: BoxDecoration(color: scheme.surfaceContainerHigh),
                children: [
                  header(l10n.prayerGuideColumnPrayer),
                  header(l10n.prayerGuideColumnRakat),
                  header(l10n.prayerGuideColumnRecitation),
                  header(l10n.prayerGuideColumnBefore),
                  header(l10n.prayerGuideColumnAfter),
                ],
              ),
              for (final row in rows)
                TableRow(
                  children: [
                    for (final cell in [
                      Text(
                        _prayerName(l10n, row.prayer),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                      Text(
                        digits(row.rakat),
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        _recitation(l10n, row.recitation),
                        style: theme.textTheme.bodyMedium,
                      ),
                      _SunnahCell(sunnah: row.before),
                      _SunnahCell(sunnah: row.after),
                    ])
                      TableRowInkWell(
                        onTap: () => context.push(
                          AppRoute.prayerGuideTopicPath(row.topicId),
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: AppTokens.minTarget,
                          ),
                          child: Padding(padding: padding, child: cell),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cards extends ConsumerWidget {
  const _Cards({required this.rows});

  final List<ComparisonRow> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    Widget fact(String label, Widget value) => Padding(
      padding: const EdgeInsetsDirectional.only(top: AppTokens.spaceSmall),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            value,
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in rows)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: AppTokens.spaceMedium,
            ),
            child: AppCard(
              padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
              onTap: () =>
                  context.push(AppRoute.prayerGuideTopicPath(row.topicId)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _prayerName(l10n, row.prayer),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  fact(
                    l10n.prayerGuideColumnRakat,
                    Text(digits(row.rakat), style: theme.textTheme.titleMedium),
                  ),
                  fact(
                    l10n.prayerGuideColumnRecitation,
                    Text(
                      _recitation(l10n, row.recitation),
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                  fact(
                    l10n.prayerGuideColumnBefore,
                    _SunnahCell(sunnah: row.before),
                  ),
                  fact(
                    l10n.prayerGuideColumnAfter,
                    _SunnahCell(sunnah: row.after),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
