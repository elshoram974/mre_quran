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
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/app_tile_grid.dart';
import '../../../core/widgets/empty_state.dart';
import '../../settings/application/digits_provider.dart';
import '../application/arbaeen_providers.dart';
import '../application/arbaeen_search.dart';
import '../domain/arbaeen.dart';

/// The forty hadith of an-Nawawi: one button that goes on from where the
/// person stopped, the hadith of the day, a search, and the whole list, each
/// marked once it is learnt.
class ArbaeenPage extends ConsumerStatefulWidget {
  /// Creates the page.
  const ArbaeenPage({super.key});

  @override
  ConsumerState<ArbaeenPage> createState() => _ArbaeenPageState();
}

class _ArbaeenPageState extends ConsumerState<ArbaeenPage> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(int number) =>
      unawaited(context.push<void>(AppRoute.arbaeenHadithPath(number)));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final book = ref.watch(arbaeenBookProvider);
    final learnt = ref.watch(
      arbaeenProvider.select((p) => p.value?.memorised ?? const <int>{}),
    );
    final last = ref.watch(arbaeenProvider.select((p) => p.value?.last));
    final today = ref.watch(hadithOfTheDayProvider);
    final hadiths = book.value;
    final searching = _search.text.trim().isNotEmpty;

    Widget tile(Hadith hadith, {Key? key}) {
      final done = learnt.contains(hadith.number);
      return AppTileCard(
        key: key ?? ValueKey(hadith.number),
        leading: AppIconBadge.text(digits(hadith.number), emphasized: done),
        // Isolated as Arabic, so its "…" ends the words in English too.
        title: '\u2067${hadith.opening()}\u2069',
        subtitle: done ? l10n.arbaeenLearnt : null,
        trailing: done
            ? ExcludeSemantics(
                child: Icon(
                  Icons.star_rounded,
                  color: theme.colorScheme.primary,
                ),
              )
            : null,
        onTap: () => _open(hadith.number),
      );
    }

    return AppPageScaffold(
      title: l10n.arbaeenTitle,
      loading: book.isLoading && !book.hasValue,
      body: book.hasError && !book.hasValue
          ? EmptyState(
              icon: Icons.error_outline,
              title: l10n.arbaeenLoadError,
              message: '',
              actionLabel: l10n.retry,
              onAction: () => ref.invalidate(arbaeenBookProvider),
            )
          : ContentContainer(
              child: ListView(
                padding: pagePadding(context),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  AppHeroCard(
                    watermark: Icons.menu_book_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.arbaeenIntro,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceMedium),
                        ExcludeSemantics(
                          child: LinearProgressIndicator(
                            value: learnt.length / ArbaeenBook.count,
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceSmall),
                        Text(
                          l10n.arbaeenMemorisedCount(
                            digits(learnt.length),
                            digits(ArbaeenBook.count),
                          ),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceMedium),
                        FilledButton.icon(
                          key: const ValueKey('arbaeen-go'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(
                              AppTokens.minTarget,
                            ),
                          ),
                          onPressed: () => _open(last ?? 1),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(
                            last == null
                                ? l10n.arbaeenStart
                                : l10n.arbaeenContinue(digits(last)),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hadiths != null && !searching) ...[
                    const SizedBox(height: AppTokens.spaceLarge),
                    AppSectionHeader(title: l10n.arbaeenTodayTitle),
                    tile(
                      hadiths.byNumber(today)!,
                      key: const ValueKey('arbaeen-today'),
                    ),
                  ],
                  const SizedBox(height: AppTokens.spaceLarge),
                  MRETextField(
                    controller: _search,
                    hintText: l10n.arbaeenSearchHint,
                    prefixIcon: const Icon(Icons.search),
                    showClearButton: true,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: AppTokens.spaceLarge),
                  if (hadiths != null)
                    if (searching)
                      if (searchHadith(hadiths, _search.text).isEmpty)
                        Padding(
                          padding: const EdgeInsetsDirectional.all(
                            AppTokens.spaceLarge,
                          ),
                          child: Text(
                            l10n.arbaeenNoMatch,
                            textAlign: TextAlign.center,
                          ),
                        )
                      else
                        AppTileGrid(
                          children: [
                            for (final h in searchHadith(hadiths, _search.text))
                              tile(h),
                          ],
                        )
                    else ...[
                      AppSectionHeader(title: l10n.arbaeenListTitle),
                      AppTileGrid(
                        children: [for (final h in hadiths.hadiths) tile(h)],
                      ),
                    ],
                ],
              ),
            ),
    );
  }
}
