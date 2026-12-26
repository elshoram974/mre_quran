import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../settings/application/digits_provider.dart';
import '../application/recitation_storage_providers.dart';
import '../domain/qiraa.dart';
import 'recitation_storage_format.dart';

/// The name of a reading, or «أخرى» for one the catalogue no longer has.
String readingName(BuildContext context, String readingId) {
  if (readingId == unknownReadingId) return context.l10n.recStorageOtherReading;
  return Qiraa.byId(readingId).name(context.l10n.localeName);
}

/// The total space used, with a bar of how it splits by reading.
class RecitationStorageSummary extends ConsumerWidget {
  /// Creates the card for [storage].
  const RecitationStorageSummary({
    super.key,
    required this.storage,
    this.heard = 0,
  });

  /// What is saved.
  final RecitationStorage storage;

  /// What was heard and kept, apart from the saved files.
  final int heard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(displayDigitsFormatterProvider);
    final total = formatStorageSize(l10n, storage.totalBytes + heard, digits);
    final readings = storage.readingIds;
    final colors = _segmentColors(theme.colorScheme);
    return AppCard(
      padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
      child: Semantics(
        container: true,
        label: '${l10n.recStorageTotalLabel}: $total',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.recStorageTotalLabel,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTokens.spaceHairline),
            Text(total, style: theme.textTheme.headlineMedium),
            const SizedBox(height: AppTokens.spaceMedium),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTokens.radiusBadge),
              child: SizedBox(
                height: AppTokens.spaceMedium,
                child: Row(
                  key: const ValueKey('recStorageSplit'),
                  // A bare colour has no height of its own.
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < readings.length; i++)
                      if (storage.bytesOfReading(readings[i]) > 0)
                        Expanded(
                          flex: storage.bytesOfReading(readings[i]),
                          child: ColoredBox(color: colors[i % colors.length]),
                        ),
                    if (heard > 0)
                      Expanded(
                        flex: heard,
                        child: ColoredBox(
                          color: colors[readings.length % colors.length],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceMedium),
            Wrap(
              spacing: AppTokens.spaceLarge,
              runSpacing: AppTokens.spaceSmall,
              children: [
                for (var i = 0; i < readings.length; i++)
                  _LegendDot(
                    color: colors[i % colors.length],
                    label:
                        '${readingName(context, readings[i])} · '
                        '${formatStorageSize(l10n, storage.bytesOfReading(readings[i]), digits)}',
                  ),
                if (heard > 0)
                  _LegendDot(
                    color: colors[readings.length % colors.length],
                    label:
                        '${l10n.recHeardTitle} · '
                        '${formatStorageSize(l10n, heard, digits)}',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static List<Color> _segmentColors(ColorScheme scheme) => [
    scheme.primary,
    scheme.tertiary,
    scheme.secondary,
    scheme.outline,
  ];
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: const SizedBox.square(dimension: AppTokens.spaceMedium),
      ),
      const SizedBox(width: AppTokens.spaceSmall),
      Flexible(
        child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
      ),
    ],
  );
}
