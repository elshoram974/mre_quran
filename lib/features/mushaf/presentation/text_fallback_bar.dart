import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../application/printed_fallback.dart';
import '../application/reading_position_provider.dart';

/// Says, for as long as the typeset text stands in for the printed pages
/// because there is no internet, which Mushaf this is, with the way back to
/// the printed Mushaf of the same reading.
class TextFallbackBar extends ConsumerWidget {
  /// Creates the bar.
  const TextFallbackBar({super.key});

  Future<void> _back(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final stillOffline = context.l10n.textFallbackStillOffline;
    final page = ref.read(readingPositionProvider).value;
    if (page == null) return;
    final shown = await ref
        .read(printedFallbackProvider.notifier)
        .backToPrinted(page);
    if (!shown) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(AppSnackBar(stillOffline));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: AppTokens.spaceMedium,
          end: AppTokens.spaceSmall,
        ),
        child: Row(
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: AppTokens.iconSmall,
              color: scheme.onSecondaryContainer,
            ),
            const SizedBox(width: AppTokens.spaceSmall),
            Expanded(
              child: Text(
                l10n.textFallbackBar,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.onSecondaryContainer,
                ),
              ),
            ),
            TextButton(
              onPressed: () => _back(context, ref),
              child: Text(l10n.textFallbackPrinted),
            ),
          ],
        ),
      ),
    );
  }
}
