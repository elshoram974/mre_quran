import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_group_card.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_reading_blocks.dart';
import '../../../core/widgets/app_reading_text.dart';
import '../../settings/application/digits_provider.dart';
import '../domain/prayer_guide.dart';

/// One block of a topic's text, drawn by its kind, so the topic reads in
/// layers: headings with an accent bar, prose set by [AppReadingText], steps on
/// a numbered line, bullets with accent dots, facts as label and value, and
/// notes on where the schools differ set apart. The guide's text is Arabic
/// whatever the interface language is; the page sets the direction.
class GuideBlockView extends StatelessWidget {
  /// Creates the view of [block].
  const GuideBlockView({super.key, required this.block});

  /// What to draw.
  final GuideBlock block;

  /// Room above [block] when it follows [previous] (null for the first), so
  /// a heading opens a new layer and its text keeps close under it.
  static double gapBefore(GuideBlock block, GuideBlock? previous) =>
      switch ((block, previous)) {
        (_, null) => 0,
        (GuideHeading(), _) => AppTokens.spaceSection,
        (_, GuideHeading()) => AppTokens.spaceMedium,
        _ => AppTokens.spaceLarge,
      };

  @override
  Widget build(BuildContext context) => switch (block) {
    GuideParagraph(:final text) => AppReadingText(text),
    GuideHeading(:final text) => AppReadingHeading(text),
    GuideNote(:final text) => GuideNoteView(text),
    GuideSteps(:final items) => _Steps(items: items),
    GuideBullets(:final items) => _Bullets(items: items),
    GuideFacts(:final items) => _Facts(items: items),
  };
}

/// A note on where the schools differ, set apart from the text around it.
class GuideNoteView extends StatelessWidget {
  /// Creates the note reading [text].
  const GuideNoteView(this.text, {super.key});

  /// The words.
  final String text;

  @override
  Widget build(BuildContext context) => AppReadingCallout(
    icon: Icons.balance_outlined,
    child: AppReadingText(text),
  );
}

/// Numbered steps on a line: each number in an accent badge, joined to the
/// next by a thin rule, so the order reads at a glance.
class _Steps extends ConsumerWidget {
  const _Steps({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final digits = ref.watch(digitsFormatterProvider);
    final rule = Theme.of(context).colorScheme.outlineVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++)
          Stack(
            children: [
              Padding(
                padding: EdgeInsetsDirectional.only(
                  bottom: i == items.length - 1 ? 0 : AppTokens.spaceLarge,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppIconBadge.text(digits(i + 1)),
                    const SizedBox(width: AppTokens.spaceMedium),
                    Expanded(child: AppReadingText(items[i])),
                  ],
                ),
              ),
              // The rule down to the next step's badge.
              if (i < items.length - 1)
                PositionedDirectional(
                  start: (AppTokens.badgeSmall - AppTokens.spaceHairline) / 2,
                  top: AppTokens.badgeSmall + AppTokens.spaceTiny,
                  bottom: AppTokens.spaceTiny,
                  width: AppTokens.spaceHairline,
                  child: ExcludeSemantics(child: ColoredBox(color: rule)),
                ),
            ],
          ),
      ],
    );
  }
}

class _Bullets extends StatelessWidget {
  const _Bullets({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < items.length; i++)
        Padding(
          padding: EdgeInsetsDirectional.only(
            top: i == 0 ? 0 : AppTokens.spaceMedium,
          ),
          child: AppReadingBullet(items[i]),
        ),
    ],
  );
}

class _Facts extends StatelessWidget {
  const _Facts({required this.items});

  final List<({String label, String value})> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppGroupCard(
      children: [
        for (final item in items)
          // Label above value: a long value keeps the whole width, which
          // matters most with large text.
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppTokens.cardPadding,
                vertical: AppTokens.spaceMedium,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    item.label,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceTiny),
                  AppReadingText(item.value),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
