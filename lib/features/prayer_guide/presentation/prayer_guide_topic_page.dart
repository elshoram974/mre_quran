import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../adhkar/application/adhkar_providers.dart';
import '../../adhkar/presentation/adhkar_steps_sheet.dart';
import '../application/prayer_guide_providers.dart';
import '../domain/prayer_guide.dart';
import 'guide_blocks.dart';
import 'guide_evidence.dart';
import 'prayer_guide_page.dart';

/// One topic of the guide: its text, the adhkar that go with it, and its
/// evidence.
class PrayerGuideTopicPage extends ConsumerWidget {
  /// Creates the page of the topic with [topicId].
  const PrayerGuideTopicPage({super.key, required this.topicId});

  /// Id of the topic to show.
  final String topicId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final guide = ref.watch(prayerGuideProvider);
    final topic = guide.value?.topicById(topicId);
    return AppPageScaffold(
      title: topic?.title ?? l10n.prayerGuideTitle,
      // What is shown stays while the guide reloads.
      body: topic != null
          ? _Content(topic: topic)
          : guide.isLoading
          ? const PrayerGuideSkeleton()
          : PrayerGuideLoadError(
              onRetry: () => ref.invalidate(prayerGuideProvider),
            ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.topic});

  final GuideTopic topic;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return ContentContainer(
      child: ListView(
        padding: pagePadding(context),
        children: [
          // The guide is Arabic whatever the interface language is.
          Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  topic.summary,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: AppTokens.proseLineHeight,
                  ),
                ),
                for (final block in topic.blocks) ...[
                  const SizedBox(height: AppTokens.spaceLarge),
                  GuideBlockView(block: block),
                ],
              ],
            ),
          ),
          if (topic.adhkar.isNotEmpty) _RelatedAdhkar(ids: topic.adhkar),
          const SizedBox(height: AppTokens.spaceSection),
          AppSectionHeader(title: l10n.prayerGuideEvidence),
          for (final evidence in topic.evidence)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: AppTokens.spaceSmall,
              ),
              child: GuideEvidenceTile(evidence: evidence),
            ),
        ],
      ),
    );
  }
}

/// The adhkar lists that go with a topic; each opens in the adhkar's own
/// sheet. A list the adhkar do not have is left out, and the heading with it
/// when none is left.
class _RelatedAdhkar extends ConsumerWidget {
  const _RelatedAdhkar({required this.ids});

  final List<String> ids;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(adhkarCatalogProvider).value;
    final language = Localizations.localeOf(context).languageCode;
    final collections = [for (final id in ids) ?catalog?.byId(id)];
    if (collections.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppTokens.spaceSection),
        AppSectionHeader(title: context.l10n.prayerGuideRelated),
        for (final collection in collections)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: AppTokens.spaceSmall,
            ),
            child: AppTileCard(
              key: ValueKey(collection.id),
              icon: Icons.auto_stories_outlined,
              title: collection.title(language),
              onTap: () =>
                  AdhkarSteps.show(context, collectionId: collection.id),
            ),
          ),
      ],
    );
  }
}
