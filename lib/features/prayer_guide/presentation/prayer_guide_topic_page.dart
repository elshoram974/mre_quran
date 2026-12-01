import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_reading_text.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../adhkar/application/adhkar_providers.dart';
import '../../adhkar/presentation/adhkar_steps_sheet.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/presentation/reading_text_pinch.dart';
import '../application/guide_reading.dart';
import '../application/prayer_guide_providers.dart';
import '../domain/prayer_guide.dart';
import 'guide_blocks.dart';
import 'guide_evidence.dart';
import 'guide_steps_sheet.dart';
import 'prayer_guide_page.dart';

/// One topic of the guide: its text, the adhkar that go with it, its
/// evidence folded under one row, and the way on to the next topic.
///
/// A topic with a long list of steps offers them one at a time first
/// ([GuideStepsSheet]), so the person has one thing to do on arrival.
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
      title: topic?.title ?? l10n.toolsPrayer,
      // The bundled guide comes in a moment: until then the page shows no
      // placeholder, and the bar says it is loading.
      loading: topic == null && guide.isLoading,
      // What is shown stays while the guide reloads.
      body: topic != null
          ? _Content(
              topic: topic,
              next: topicAfter(guide.requireValue, topicId),
            )
          : guide.isLoading
          ? const SizedBox.shrink()
          : PrayerGuideLoadError(
              onRetry: () => ref.invalidate(prayerGuideProvider),
            ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.topic, required this.next});

  final GuideTopic topic;

  /// The topic after this one in the guide, if any.
  final GuideTopic? next;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final walk = guideWalk(topic);
    final next = this.next;
    final bodyLarge = theme.textTheme.bodyLarge!;
    return ContentContainer(
      // Short lines read more easily than a line across a wide window.
      maxWidth: AppTokens.readingMaxWidth,
      // Two fingers change the size of the guide's words, as in the adhkar
      // and by the same setting; the tiles and buttons stay as they are.
      child: ReadingTextPinch(
        scalesReadingText: true,
        child: ListView(
          padding: pagePadding(context),
          children: [
            // The guide is Arabic whatever the interface language is.
            Directionality(
              textDirection: TextDirection.rtl,
              child: AppReadingText(
                topic.summary,
                // The lead: a size above the text it opens.
                style: bodyLarge.copyWith(
                  fontSize: bodyLarge.fontSize! * AppTokens.readingLeadScale,
                  fontWeight: FontWeight.w500,
                  height: AppTokens.proseLineHeight,
                ),
              ),
            ),
            if (walk != null) ...[
              const SizedBox(height: AppTokens.spaceLarge),
              FilledButton(
                onPressed: () => GuideStepsSheet.show(
                  context,
                  title: topic.title,
                  walk: walk,
                ),
                child: Text(l10n.prayerGuideStepByStep),
              ),
            ],
            const SizedBox(height: AppTokens.spaceSection),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < topic.blocks.length; i++) ...[
                    SizedBox(
                      height: GuideBlockView.gapBefore(
                        topic.blocks[i],
                        i == 0 ? null : topic.blocks[i - 1],
                      ),
                    ),
                    GuideBlockView(block: topic.blocks[i]),
                  ],
                ],
              ),
            ),
            if (topic.adhkar.isNotEmpty) _RelatedAdhkar(ids: topic.adhkar),
            const SizedBox(height: AppTokens.spaceSection),
            _EvidenceFold(
              key: ValueKey('evidence:${topic.id}'),
              evidence: topic.evidence,
            ),
            if (next != null) ...[
              const SizedBox(height: AppTokens.spaceSection),
              AppTileCard(
                key: const ValueKey('nextTopic'),
                title: l10n.prayerGuideNextTopic,
                subtitle: next.title,
                // In place of this topic, so back returns to the guide.
                onTap: () => context.pushReplacement(
                  AppRoute.prayerGuideTopicPath(next.id),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The topic's evidence as one row saying how much there is; a tap unfolds
/// it in place, each piece read as a quotation ([GuideEvidenceView]). Folded
/// first, so the evidence does not double the page for someone reading the
/// text.
class _EvidenceFold extends ConsumerStatefulWidget {
  const _EvidenceFold({super.key, required this.evidence});

  final List<GuideEvidence> evidence;

  @override
  ConsumerState<_EvidenceFold> createState() => _EvidenceFoldState();
}

class _EvidenceFoldState extends ConsumerState<_EvidenceFold> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final still = MediaQuery.disableAnimationsOf(context);
    final duration = still ? Duration.zero : AppTokens.motionMedium;
    final count = widget.evidence.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: _open,
          child: AppTileCard(
            icon: Icons.menu_book_outlined,
            title: l10n.prayerGuideEvidence,
            subtitle: l10n.prayerGuideEvidenceCount(count, digits(count)),
            trailing: AnimatedRotation(
              turns: _open ? 0.5 : 0,
              duration: duration,
              child: const Icon(Icons.expand_more),
            ),
            onTap: () => setState(() => _open = !_open),
          ),
        ),
        AnimatedSize(
          duration: duration,
          curve: Curves.easeOutCubic,
          alignment: AlignmentDirectional.topCenter,
          child: _open
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final evidence in widget.evidence)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          top: AppTokens.spaceLarge,
                        ),
                        child: GuideEvidenceView(evidence: evidence),
                      ),
                  ],
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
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
