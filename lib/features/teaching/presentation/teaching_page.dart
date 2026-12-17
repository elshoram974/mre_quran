import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_hero_card.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/app_tile_grid.dart';
import '../../../core/widgets/empty_state.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/teaching_providers.dart';
import '../domain/teaching.dart';

/// The children's lessons: every surah, the first ones a child is taught at
/// the top, each marked once it is memorised, with a search for any of them.
class TeachingPage extends ConsumerStatefulWidget {
  /// Creates the page.
  const TeachingPage({super.key});

  @override
  ConsumerState<TeachingPage> createState() => _TeachingPageState();
}

class _TeachingPageState extends ConsumerState<TeachingPage> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(int surah) =>
      unawaited(context.push<void>(AppRoute.teachingSurahPath(surah)));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final digits = ref.watch(digitsFormatterProvider);
    final metadata = ref.watch(quranMetadataProvider);
    final memorised = ref.watch(
      teachingProvider.select((p) => p.value?.memorised ?? const <int>{}),
    );
    final place = ref.watch(teachingProvider.select((p) => p.value?.place));
    final surahs = metadata.value?.surahs;
    final path = ref.watch(teachingPathProvider);
    final order = ref.watch(
      teachingProvider.select((p) => p.value?.order ?? TeachingOrder.backwards),
    );
    final searching = _search.text.trim().isNotEmpty;
    final found = searching
        ? ref.watch(indexSearcherProvider).value?.surahs(_search.text) ??
              const <Surah>[]
        : const <Surah>[];

    Widget tile(Surah surah) {
      final done = memorised.contains(surah.number);
      return AppTileCard(
        key: ValueKey(surah.number),
        leading: AppIconBadge.text(digits(surah.number), emphasized: done),
        title: surah.nameIn(language),
        subtitle: [
          l10n.ayahCount(surah.ayahCount, digits(surah.ayahCount)),
          if (done) l10n.teachingMemorised,
        ].join(' · '),
        trailing: done
            ? ExcludeSemantics(
                child: Icon(
                  Icons.star_rounded,
                  color: theme.colorScheme.primary,
                ),
              )
            : null,
        onTap: () => _open(surah.number),
      );
    }

    Widget group(String title, String note, List<int> numbers) {
      final done = numbers.where(memorised.contains).length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionHeader(
            title: title,
            subtitle: l10n.teachingGroupProgress(
              note,
              digits(done),
              digits(numbers.length),
            ),
          ),
          AppTileGrid(
            children: [for (final number in numbers) tile(surahs![number - 1])],
          ),
        ],
      );
    }

    return AppPageScaffold(
      title: l10n.teachingTitle,
      loading: metadata.isLoading && !metadata.hasValue,
      body: metadata.hasError && !metadata.hasValue
          ? EmptyState(
              icon: Icons.error_outline,
              title: l10n.teachingLoadError,
              message: '',
              actionLabel: l10n.retry,
              onAction: () => ref.invalidate(quranMetadataProvider),
            )
          : ContentContainer(
              child: ListView(
                padding: pagePadding(context),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  AppHeroCard(
                    watermark: Icons.school_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.teachingIntro,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceMedium),
                        ExcludeSemantics(
                          child: LinearProgressIndicator(
                            value: memorised.length / teachingSurahs.length,
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceSmall),
                        Text(
                          l10n.teachingMemorisedCount(
                            digits(memorised.length),
                            digits(teachingSurahs.length),
                          ),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        // One tap goes back to where the last lesson was, or,
                        // before the first, to the first surah.
                        if (surahs != null) ...[
                          const SizedBox(height: AppTokens.spaceMedium),
                          FilledButton.icon(
                            key: const ValueKey('teaching-go'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(
                                AppTokens.minTarget,
                              ),
                            ),
                            onPressed: () => _open(place?.surah ?? 1),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text(
                              place == null
                                  ? l10n.teachingStart
                                  : l10n.teachingContinue(
                                      surahs[place.surah - 1].nameIn(language),
                                      digits(place.ayah),
                                    ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceLarge),
                  MRETextField(
                    controller: _search,
                    hintText: l10n.teachingSearchHint,
                    prefixIcon: const Icon(Icons.search),
                    showClearButton: true,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: AppTokens.spaceLarge),
                  if (surahs != null && searching)
                    if (found.isEmpty)
                      Padding(
                        padding: const EdgeInsetsDirectional.all(
                          AppTokens.spaceLarge,
                        ),
                        child: Text(
                          l10n.teachingNoMatch,
                          textAlign: TextAlign.center,
                        ),
                      )
                    else
                      AppTileGrid(children: [for (final s in found) tile(s)])
                  else if (surahs != null) ...[
                    // The order the surahs are taught in is the person's to choose.
                    AppSectionHeader(title: l10n.teachingOrderTitle),
                    AppSegmentedControl<TeachingOrder>(
                      segments: {
                        TeachingOrder.backwards: l10n.teachingOrderBackwards,
                        TeachingOrder.byPage: l10n.teachingOrderByPage,
                      },
                      value: order,
                      onChanged: (chosen) => unawaited(
                        ref.read(teachingProvider.notifier).setOrder(chosen),
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceSmall),
                    Text(switch (order) {
                      TeachingOrder.backwards =>
                        l10n.teachingOrderBackwardsNote,
                      TeachingOrder.byPage => l10n.teachingOrderByPageNote,
                    }, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: AppTokens.spaceLarge),
                    group(
                      l10n.teachingGroupFirst,
                      order == TeachingOrder.byPage
                          ? l10n.teachingGroupFirstNotePages
                          : l10n.teachingGroupFirstNote,
                      path.first,
                    ),
                    const SizedBox(height: AppTokens.spaceLarge),
                    group(
                      l10n.teachingGroupRest,
                      l10n.teachingGroupRestNote,
                      path.rest,
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
