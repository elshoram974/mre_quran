import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_group_card.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../settings/application/digits_provider.dart';
import '../domain/prayer_guide.dart';

/// The icon of a guide section.
IconData guideIconData(GuideIcon icon) => switch (icon) {
  GuideIcon.mosque => Icons.mosque_outlined,
  GuideIcon.steps => Icons.format_list_numbered,
  GuideIcon.sunnah => Icons.add_circle_outline,
  GuideIcon.night => Icons.nights_stay_outlined,
  GuideIcon.eid => Icons.celebration_outlined,
  GuideIcon.special => Icons.healing_outlined,
};

/// One block of a topic's text, drawn by its kind. The guide's text is
/// Arabic whatever the interface language is; the page sets the direction.
class GuideBlockView extends StatelessWidget {
  /// Creates the view of [block].
  const GuideBlockView({super.key, required this.block});

  /// What to draw.
  final GuideBlock block;

  @override
  Widget build(BuildContext context) => switch (block) {
    GuideParagraph(:final text) => _Prose(text),
    GuideHeading(:final text) => Padding(
      padding: const EdgeInsetsDirectional.only(top: AppTokens.spaceSmall),
      child: AppSectionHeader(title: text),
    ),
    GuideNote(:final text) => AppNotice(text, icon: Icons.balance_outlined),
    GuideSteps(:final items) => _Steps(items: items),
    GuideBullets(:final items) => _Bullets(items: items),
    GuideFacts(:final items) => _Facts(items: items),
  };
}

class _Prose extends StatelessWidget {
  const _Prose(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.bodyLarge
        ?.copyWith(height: AppTokens.proseLineHeight),
  );
}

class _Steps extends ConsumerWidget {
  const _Steps({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final digits = ref.watch(digitsFormatterProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: EdgeInsetsDirectional.only(
              top: i == 0 ? 0 : AppTokens.spaceMedium,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIconBadge.text(digits(i + 1)),
                const SizedBox(width: AppTokens.spaceMedium),
                Expanded(child: _Prose(items[i])),
              ],
            ),
          ),
      ],
    );
  }
}

class _Bullets extends StatelessWidget {
  const _Bullets({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyLarge;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: EdgeInsetsDirectional.only(
              top: i == 0 ? 0 : AppTokens.spaceSmall,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Text(
                    '•',
                    style: style?.copyWith(
                      color: theme.colorScheme.primary,
                      height: AppTokens.proseLineHeight,
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.spaceSmall),
                Expanded(child: _Prose(items[i])),
              ],
            ),
          ),
      ],
    );
  }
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
                  Text(item.value, style: theme.textTheme.bodyLarge),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
