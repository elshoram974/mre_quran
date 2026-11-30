import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_section_header.dart';
import '../application/prayer_guide_providers.dart';
import '../domain/prayer_guide.dart';
import 'guide_blocks.dart';
import 'prayer_comparison_table.dart';
import 'prayer_guide_page.dart';

/// The five prayers and Jumu'ah in one table, with the notes under it.
class PrayerGuideComparePage extends ConsumerWidget {
  /// Creates the page.
  const PrayerGuideComparePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final guide = ref.watch(prayerGuideProvider);
    return AppPageScaffold(
      title: l10n.prayerGuideCompare,
      body: guide.when(
        skipLoadingOnRefresh: true,
        loading: () => const PrayerGuideSkeleton(),
        error: (_, _) => PrayerGuideLoadError(
          onRetry: () => ref.invalidate(prayerGuideProvider),
        ),
        data: (data) => _Content(comparison: data.comparison),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.comparison});

  final PrayerComparison comparison;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ContentContainer(
      child: ListView(
        padding: pagePadding(context),
        children: [
          AppNotice(l10n.prayerGuideRowHint, icon: Icons.touch_app_outlined),
          const SizedBox(height: AppTokens.spaceMedium),
          PrayerComparisonTable(comparison: comparison),
          const SizedBox(height: AppTokens.spaceLarge),
          AppSectionHeader(title: l10n.prayerGuideNotes),
          // The notes are Arabic whatever the interface language is.
          Directionality(
            textDirection: TextDirection.rtl,
            child: GuideBlockView(block: GuideBullets(comparison.notes)),
          ),
        ],
      ),
    );
  }
}
