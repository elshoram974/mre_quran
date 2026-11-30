import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../application/prayer_guide_providers.dart';
import '../domain/prayer_guide.dart';
import 'guide_blocks.dart';
import 'prayer_guide_routes.dart';

/// The prayer guide: its own search, the table of the five prayers, and the
/// sections with their topics. A topic opens on a page of its own
/// ([PrayerGuideRoute]).
class PrayerGuidePage extends StatelessWidget {
  /// Creates the page.
  const PrayerGuidePage({super.key});

  @override
  Widget build(BuildContext context) => AppPageScaffold(
    title: context.l10n.prayerGuideTitle,
    body: const _Body(),
  );
}

class _Body extends ConsumerStatefulWidget {
  const _Body();

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final guide = ref.watch(prayerGuideProvider);
    final padding = pagePadding(context);
    final query = _query.text.trim();
    return ContentContainer(
      child: Column(
        children: [
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              padding.start,
              padding.top,
              padding.end,
              AppTokens.spaceSmall,
            ),
            child: MRETextField(
              controller: _query,
              hintText: l10n.prayerGuideSearchHint,
              prefixIcon: const Icon(Icons.search),
              showClearButton: true,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: guide.when(
              skipLoadingOnRefresh: true,
              loading: () => const PrayerGuideSkeleton(),
              error: (_, _) => PrayerGuideLoadError(
                onRetry: () => ref.invalidate(prayerGuideProvider),
              ),
              data: (data) => query.isEmpty
                  ? _Browse(guide: data)
                  : _Results(guide: data, query: query),
            ),
          ),
        ],
      ),
    );
  }
}

/// List padding below the search field.
EdgeInsetsDirectional _listPadding(BuildContext context) {
  final padding = pagePadding(context);
  return EdgeInsetsDirectional.fromSTEB(
    padding.start,
    AppTokens.spaceSmall,
    padding.end,
    padding.bottom,
  );
}

class _Browse extends StatelessWidget {
  const _Browse({required this.guide});

  final PrayerGuide guide;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: _listPadding(context),
      children: [
        AppTileCard(
          icon: Icons.table_chart_outlined,
          title: l10n.prayerGuideCompare,
          subtitle: l10n.prayerGuideCompareHint,
          onTap: () => PrayerGuideRoute.openComparison(context),
        ),
        for (final section in guide.sections) ...[
          const SizedBox(height: AppTokens.spaceSection),
          AppSectionHeader(title: section.title, subtitle: section.summary),
          for (final topic in section.topics)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: AppTokens.spaceSmall,
              ),
              child: AppTileCard(
                key: ValueKey(topic.id),
                icon: guideIconData(section.icon),
                title: topic.title,
                subtitle: topic.summary,
                onTap: () => PrayerGuideRoute.openTopic(context, topic.id),
              ),
            ),
        ],
        const SizedBox(height: AppTokens.spaceLarge),
        AppNotice(l10n.prayerGuideAbout),
      ],
    );
  }
}

/// Topics matching the search, from the guide only.
class _Results extends ConsumerWidget {
  const _Results({required this.guide, required this.query});

  final PrayerGuide guide;
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final index = ref.watch(prayerGuideSearchIndexProvider).value;
    if (index == null) return const PrayerGuideSkeleton();
    final hits = index.search(query);
    if (hits.isEmpty) {
      return EmptyState(
        icon: Icons.search_off,
        title: l10n.noResults,
        message: '',
      );
    }
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: _listPadding(context),
      children: [
        AppSectionHeader(title: l10n.prayerGuideResults),
        for (final hit in hits)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: AppTokens.spaceSmall,
            ),
            child: AppTileCard(
              key: ValueKey(hit.topicId),
              icon: guideIconData(
                guide.sectionOf(hit.topicId)?.icon ?? GuideIcon.mosque,
              ),
              title: hit.title,
              subtitle: hit.snippet,
              onTap: () => PrayerGuideRoute.openTopic(context, hit.topicId),
            ),
          ),
      ],
    );
  }
}

/// The guide's first load: rows shaped like its tiles.
class PrayerGuideSkeleton extends StatelessWidget {
  /// Creates the skeleton.
  const PrayerGuideSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: _listPadding(context),
    child: const AppShimmer(
      child: Column(
        children: [
          SkeletonBox(height: 84, radius: AppTokens.radiusCard),
          SizedBox(height: AppTokens.spaceMedium),
          SkeletonBox(height: 84, radius: AppTokens.radiusCard),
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
