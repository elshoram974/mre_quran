import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_hero_card.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/app_tile_grid.dart';
import '../../../core/widgets/empty_state.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../settings/application/digits_provider.dart';
import '../application/teaching_providers.dart';
import '../domain/teaching.dart';

/// The children's lessons: the surahs a child is taught first, each marked
/// once it is memorised.
class TeachingPage extends ConsumerWidget {
  /// Creates the page.
  const TeachingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
    final count = l10n.teachingMemorisedCount(
      digits(memorised.length),
      digits(teachingSurahs.length),
    );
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
                          count,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        // One tap goes back to where the last lesson was.
                        if (place != null && surahs != null) ...[
                          const SizedBox(height: AppTokens.spaceMedium),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(
                                AppTokens.minTarget,
                              ),
                            ),
                            onPressed: () => unawaited(
                              context.push<void>(
                                AppRoute.teachingSurahPath(place.surah),
                              ),
                            ),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text(
                              l10n.teachingContinue(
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
                  if (surahs != null)
                    AppTileGrid(
                      children: [
                        for (final number in teachingSurahs)
                          AppTileCard(
                            key: ValueKey(number),
                            leading: AppIconBadge.text(
                              digits(number),
                              emphasized: memorised.contains(number),
                            ),
                            title: surahs[number - 1].nameIn(language),
                            subtitle: [
                              l10n.ayahCount(
                                surahs[number - 1].ayahCount,
                                digits(surahs[number - 1].ayahCount),
                              ),
                              if (memorised.contains(number))
                                l10n.teachingMemorised,
                            ].join(' · '),
                            trailing: memorised.contains(number)
                                ? ExcludeSemantics(
                                    child: Icon(
                                      Icons.star_rounded,
                                      color: theme.colorScheme.primary,
                                    ),
                                  )
                                : null,
                            onTap: () => unawaited(
                              context.push<void>(
                                AppRoute.teachingSurahPath(number),
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
    );
  }
}
