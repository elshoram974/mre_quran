import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../settings/application/digits_provider.dart';
import '../data/reciters_catalogue.dart';
import 'recitation_storage_format.dart';

/// The name of the reciter with [id], or the id for one no longer listed.
String reciterNameOf(BuildContext context, String id) =>
    RecitersCatalogue.byId(id)?.name(context.l10n.localeName) ?? id;

/// The total space used, with a bar of how it splits between what was
/// downloaded and what was only listened to.
class RecitationStorageSummary extends ConsumerWidget {
  /// Creates the card.
  const RecitationStorageSummary({
    super.key,
    required this.downloaded,
    required this.listened,
  });

  /// The bytes of the downloads.
  final int downloaded;

  /// The bytes of what was only listened to.
  final int listened;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(displayDigitsFormatterProvider);
    final total = formatStorageSize(l10n, downloaded + listened, digits);
    final parts = [
      if (downloaded > 0) (l10n.dlTitle, downloaded, theme.colorScheme.primary),
      if (listened > 0)
        (l10n.recHeardTitle, listened, theme.colorScheme.tertiary),
    ];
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
                    for (final (_, bytes, color) in parts)
                      Expanded(
                        flex: bytes,
                        child: ColoredBox(color: color),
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
                for (final (name, bytes, color) in parts)
                  _LegendDot(
                    color: color,
                    label: '$name · ${formatStorageSize(l10n, bytes, digits)}',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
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
