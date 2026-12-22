import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../application/rating_providers.dart';
import '../application/store_rating.dart';

/// Asks to be rated: a card at the top of the Tools tab, a calm screen, never
/// a dialog and never in the reader (D-181). It has «Rate», «Not now» and
/// «Never»; showing it counts, so a person who leaves it unanswered is not
/// asked again until the days it waits have passed.
///
/// It takes no room when it is not due.
class RatingPromptCard extends ConsumerStatefulWidget {
  /// Creates the card.
  const RatingPromptCard({super.key});

  @override
  ConsumerState<RatingPromptCard> createState() => _RatingPromptCardState();
}

class _RatingPromptCardState extends ConsumerState<RatingPromptCard> {
  bool _counted = false;

  Future<void> _rate() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final failed = context.l10n.ratePageFailed;
    final opened = await ref.read(ratingOpenerProvider)();
    if (!mounted) return;
    if (opened) {
      unawaited(ref.read(ratingProvider.notifier).rated());
    } else {
      messenger?.showSnackBar(AppSnackBar(failed));
    }
  }

  @override
  Widget build(BuildContext context) {
    final due = ref.watch(ratingPromptDueProvider);
    final still = MediaQuery.disableAnimationsOf(context);
    if (due && !_counted) {
      _counted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(ratingProvider.notifier).displayed();
      });
    }
    final notifier = ref.read(ratingProvider.notifier);
    final content = due
        ? Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: AppTokens.spaceLarge,
            ),
            child: _Card(
              onRate: () => unawaited(_rate()),
              onLater: notifier.later,
              onNever: notifier.never,
            ),
          )
        : const SizedBox(width: double.infinity);
    // With animations off nothing is animated at all (an AnimatedSize with
    // no duration lays itself out twice).
    return still
        ? content
        : AnimatedSize(
            duration: AppTokens.motionMedium,
            alignment: AlignmentDirectional.topCenter,
            child: content,
          );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.onRate,
    required this.onLater,
    required this.onNever,
  });

  final VoidCallback onRate;
  final VoidCallback onLater;
  final VoidCallback onNever;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AppCard(
      key: const ValueKey('ratingPromptCard'),
      padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppTokens.spaceMedium,
            children: [
              const AppIconBadge(Icons.star_outline),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppTokens.spaceTiny,
                  children: [
                    Text(
                      l10n.ratePromptTitle(l10n.appTitle),
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      l10n.ratePromptBody,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppTokens.spaceSmall,
            runSpacing: AppTokens.spaceSmall,
            children: [
              TextButton(
                key: const ValueKey('ratingNever'),
                onPressed: onNever,
                child: Text(l10n.ratePromptNever),
              ),
              TextButton(
                key: const ValueKey('ratingLater'),
                onPressed: onLater,
                child: Text(l10n.ratePromptLater),
              ),
              FilledButton(
                key: const ValueKey('ratingRate'),
                onPressed: onRate,
                child: Text(l10n.ratePromptRate),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
