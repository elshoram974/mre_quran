import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/search/focus_when_shown.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_late.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/empty_state.dart';
import '../../quran_index/domain/reader_destination.dart';
import '../../quran_index/presentation/index_tiles.dart';
import '../../quran_index/presentation/surah_info_sheet.dart';
import '../../settings/application/digits_provider.dart';
import '../application/ayah_texts_provider.dart';
import '../application/quran_search_results.dart';
import '../application/quran_text_providers.dart';
import '../domain/ayah_search.dart';
import '../domain/quran_search.dart';
import '../domain/quran_text.dart';
import 'ayah_result_tile.dart';

/// Search by surah, ayah, or words. Pops with the chosen Mushaf page number.
///
/// The page only sends what is typed to [quranSearchQueryProvider]; the
/// search runs off the main isolate once typing pauses, and its results come
/// from [quranSearchResultsProvider].
///
/// The page opens light: the prompt is drawn at once, while the search index
/// is built off the main isolate, and the field takes the focus, raising the
/// keyboard, once the page has come in ([FocusWhenShown]).
class QuranSearchPage extends ConsumerStatefulWidget {
  const QuranSearchPage({super.key});

  @override
  ConsumerState<QuranSearchPage> createState() => _QuranSearchPageState();
}

class _QuranSearchPageState extends ConsumerState<QuranSearchPage>
    with FocusWhenShown {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppPageScaffold(
      title: context.l10n.searchQuran,
      body: ContentContainer(
        child: Builder(builder: (context) => _body(context)),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final padding = pagePadding(context);
    final query = ref.read(quranSearchQueryProvider.notifier);
    return Column(
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            padding.start,
            padding.top,
            padding.end,
            AppTokens.spaceSmall,
          ),
          child: MRETextField(
            controller: _controller,
            focusNode: searchFocus,
            hintText: context.l10n.searchQuranHint,
            prefixIcon: const Icon(Icons.search),
            showClearButton: true,
            textInputAction: TextInputAction.search,
            onChanged: query.type,
            onFieldSubmitted: query.submit,
          ),
        ),
        const Expanded(child: _SearchBody()),
      ],
    );
  }
}

/// The prompt, the index's loading and error states, then the results.
///
/// The prompt needs no index, so it is drawn at once, while the index, first
/// asked for here, is built; a query typed before it is ready waits under
/// the shared shimmer, whose rows cannot be told before they come, and only
/// after [AppTokens.loaderDelay].
class _SearchBody extends ConsumerWidget {
  const _SearchBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final typed = ref.watch(
      quranSearchQueryProvider.select((query) => query.trim().isNotEmpty),
    );
    final search = ref.watch(quranSearchProvider);
    final results = ref.watch(quranSearchResultsProvider);
    return search.when(
      loading: () =>
          typed ? const AppLate(child: _Skeleton()) : const _Prompt(),
      error: (_, _) => EmptyState(
        icon: Icons.error_outline,
        title: l10n.searchLoadError,
        message: '',
        actionLabel: l10n.retry,
        onAction: () => ref.invalidate(quranTextDataProvider),
      ),
      data: (data) => !typed
          ? const _Prompt()
          : results.when(
              // A new query keeps the last results on screen until its own
              // arrive, a few milliseconds later.
              skipLoadingOnReload: true,
              loading: () => const SizedBox.shrink(),
              error: (_, _) => EmptyState(
                icon: Icons.error_outline,
                title: l10n.searchLoadError,
                message: '',
                actionLabel: l10n.retry,
                onAction: () => ref.invalidate(quranSearchResultsProvider),
              ),
              // The last query's results, or the prompt, until this one's come.
              data: (results) => results.query.trim().isEmpty
                  ? const _Prompt()
                  : _Results(outcome: results.outcome, text: data.ayahs.text),
            ),
    );
  }
}

/// What to search for: shown before anything is typed.
class _Prompt extends StatelessWidget {
  const _Prompt();

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: Icons.manage_search,
    title: context.l10n.searchPromptTitle,
    message: context.l10n.searchPromptBody,
  );
}

class _Results extends ConsumerWidget {
  const _Results({required this.outcome, required this.text});

  final QuranSearchOutcome outcome;
  final QuranText text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final padding = pagePadding(context);
    if (outcome.isEmpty) {
      return EmptyState(
        icon: Icons.search_off,
        title: l10n.searchNoResultsTitle,
        message: l10n.searchNoResultsBody,
      );
    }
    final metadata = text.metadata;
    final language = Localizations.localeOf(context).languageCode;
    final matches = outcome.text.matches;
    final goTo =
        outcome.direct != null ||
        outcome.surahs.isNotEmpty ||
        outcome.pages.isNotEmpty;

    Widget ayahTile(AyahMatch match) => Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        vertical: AppTokens.spaceTiny,
      ),
      child: AyahResultTile(
        surahName: metadata.surah(match.ref.surah).nameIn(language),
        ayahNumber: digits(match.ref.ayah),
        page: digits(match.page),
        text: text.mushaf(match.ref),
        fontFamily: appQuranFont(text),
        onTap: () =>
            context.pop(ReaderDestination(page: match.page, ayah: match.ref)),
      ),
    );

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(
            padding.start,
            AppTokens.spaceSmall,
            padding.end,
            padding.bottom,
          ),
          sliver: SliverList.list(
            children: [
              if (goTo) _Header(l10n.searchGoTo),
              if (outcome.direct != null) ayahTile(outcome.direct!),
              for (final (i, hit) in outcome.pages.indexed)
                IndexGroupPlace(
                  first: i == 0,
                  last: i == outcome.pages.length - 1,
                  child: _PageHitTile(hit: hit, text: text, digits: digits),
                ),
              if (outcome.pages.isNotEmpty && outcome.surahs.isNotEmpty)
                const SizedBox(height: AppTokens.spaceSmall),
              for (final (i, surah) in outcome.surahs.indexed)
                IndexGroupPlace(
                  first: i == 0,
                  last: i == outcome.surahs.length - 1,
                  child: SurahTile(
                    surah: surah,
                    digits: digits,
                    onTap: () =>
                        context.pop(ReaderDestination(page: surah.startPage)),
                    onInfo: () async {
                      final read = await showSurahInfo(
                        context,
                        metadata: metadata,
                        surah: surah,
                        digits: digits,
                      );
                      if (read && context.mounted) {
                        context.pop(ReaderDestination(page: surah.startPage));
                      }
                    },
                  ),
                ),
              if (matches.isNotEmpty) ...[
                _Header(
                  '${l10n.searchTextResults} · '
                  '${l10n.searchTextCount(outcome.text.total, digits(outcome.text.total))}',
                ),
                for (final match in matches) ayahTile(match),
                if (outcome.text.total > matches.length)
                  Padding(
                    padding: const EdgeInsetsDirectional.all(
                      AppTokens.cardPadding,
                    ),
                    child: Text(
                      l10n.searchShowingFirst(
                        digits(matches.length),
                        digits(outcome.text.total),
                      ),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PageHitTile extends StatelessWidget {
  const _PageHitTile({
    required this.hit,
    required this.text,
    required this.digits,
  });

  final PageHit hit;
  final QuranText text;
  final String Function(int) digits;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final metadata = text.metadata;
    final surah = metadata.surahAtPage(hit.page);
    final juz = metadata.juzOfPage(hit.page);
    final title = switch (hit.kind) {
      PageHitKind.page => l10n.pageNumber(digits(hit.number)),
      PageHitKind.juz => l10n.juzTitle(digits(hit.number)),
      PageHitKind.hizb => l10n.hizbTitle(digits(hit.number)),
    };
    return IndexRow(
      number: digits(hit.number),
      title: title,
      subtitle:
          '${l10n.surahTitle(surah.nameIn(Localizations.localeOf(context).languageCode))} · ${l10n.juzTitle(digits(juz.number))}',
      page: digits(hit.page),
      onTap: () => context.pop(ReaderDestination(page: hit.page)),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(4, 14, 4, 6),
    child: Semantics(
      header: true,
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    ),
  );
}

/// The results' shape while the index is built for a query already typed.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    final padding = pagePadding(context);
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(padding.start, 8, padding.end, 0),
      child: AppShimmer(
        child: Column(
          children: [
            for (var i = 0; i < 5; i++) ...[
              const SkeletonBox(height: 96),
              const SizedBox(height: 6),
            ],
          ],
        ),
      ),
    );
  }
}
