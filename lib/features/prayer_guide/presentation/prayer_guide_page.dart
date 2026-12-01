import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_directional_icon.dart';
import '../../../core/widgets/app_group_card.dart';
import '../../../core/widgets/app_hero_card.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_search_button.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/app_tile_grid.dart';
import '../../../core/widgets/empty_state.dart';
import '../application/guide_reading.dart';
import '../application/prayer_guide_providers.dart';
import '../domain/prayer_guide.dart';

/// The prayer section of the Tools tab: its own search, where to start (the
/// prayer step by step), the table of the five prayers, and the guide's
/// sections as plain lists of topic titles. A topic opens on a page of its
/// own, where its summary and details are.
class PrayerGuidePage extends ConsumerWidget {
  /// Creates the page.
  const PrayerGuidePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guide = ref.watch(prayerGuideProvider);
    return AppPageScaffold(
      title: context.l10n.toolsPrayer,
      body: guide.when(
        skipLoadingOnRefresh: true,
        loading: () => const PrayerGuideSkeleton(),
        error: (_, _) => PrayerGuideLoadError(
          onRetry: () => ref.invalidate(prayerGuideProvider),
        ),
        data: (data) => _Content(guide: data),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.guide});

  final PrayerGuide guide;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ContentContainer(
      child: ListView(
        padding: pagePadding(context),
        children: [
          AppSearchButton(
            hint: l10n.prayerGuideSearchHint,
            // The section's own search, through the guide only.
            onTap: () => context.push(AppRoute.toolsPrayerSearch.path),
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          if (guide.topicById(prayerGuideStartTopicId) case final start?) ...[
            _StartHere(topic: start),
            const SizedBox(height: AppTokens.spaceMedium),
          ],
          AppTileCard(
            icon: Icons.table_chart_outlined,
            title: l10n.prayerGuideCompare,
            subtitle: l10n.prayerGuideCompareHint,
            onTap: () => context.push(AppRoute.prayerGuideCompare.path),
          ),
          const SizedBox(height: AppTokens.spaceSection),
          // One column on a phone, two side by side wider.
          AppTileGrid(
            columns: AppTileGrid.cards,
            children: [
              for (final section in guide.sections)
                _SectionList(key: ValueKey(section.id), section: section),
            ],
          ),
          const SizedBox(height: AppTokens.spaceLarge),
          AppNotice(l10n.prayerGuideAbout),
        ],
      ),
    );
  }
}

/// The one prominent card of the page: the topic a beginner starts with.
class _StartHere extends StatelessWidget {
  const _StartHere({required this.topic});

  final GuideTopic topic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // One node for the whole card: its tap and every line of it.
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: AppHeroCard(
          onTap: () => context.push(AppRoute.prayerGuideTopicPath(topic.id)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.prayerGuideStartHere,
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: AppTokens.spaceTiny),
                    // The guide is Arabic whatever the interface language is.
                    Text(
                      topic.title,
                      textDirection: TextDirection.rtl,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppTokens.spaceTiny),
                    Text(
                      topic.summary,
                      textDirection: TextDirection.rtl,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTokens.spaceSmall),
              const AppForwardChevron(),
            ],
          ),
        ),
      ),
    );
  }
}

/// A section: its title, then its topics as plain rows in one card, each
/// only its title, so the list reads like a table of contents.
class _SectionList extends StatelessWidget {
  const _SectionList({super.key, required this.section});

  final GuideSection section;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppSectionHeader(title: section.title),
      AppGroupCard(
        children: [
          for (final topic in section.topics)
            ListTile(
              key: ValueKey(topic.id),
              title: Text(topic.title),
              trailing: const AppForwardChevron(),
              onTap: () =>
                  context.push(AppRoute.prayerGuideTopicPath(topic.id)),
            ),
        ],
      ),
    ],
  );
}

/// The guide's first load: rows shaped like its tiles.
class PrayerGuideSkeleton extends StatelessWidget {
  /// Creates the skeleton.
  const PrayerGuideSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: pagePadding(context),
    child: const AppShimmer(
      child: Column(
        children: [
          SkeletonBox(height: 52),
          SizedBox(height: AppTokens.spaceMedium),
          SkeletonBox(height: 120, radius: AppTokens.radiusCard),
          SizedBox(height: AppTokens.spaceMedium),
          SkeletonBox(height: 84, radius: AppTokens.radiusCard),
        ],
      ),
    ),
  );
}

/// The guide could not be read; [onRetry] reads it again.
class PrayerGuideLoadError extends StatelessWidget {
  /// Creates the error state.
  const PrayerGuideLoadError({super.key, required this.onRetry});

  /// Reads the guide again.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: Icons.error_outline,
    title: context.l10n.prayerGuideLoadError,
    message: '',
    actionLabel: context.l10n.retry,
    onAction: onRetry,
  );
}
