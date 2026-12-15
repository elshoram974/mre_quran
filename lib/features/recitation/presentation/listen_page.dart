import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_late.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../application/recitation_controller.dart';
import '../application/recitation_providers.dart';
import 'downloads_tile.dart';
import 'listen_head_card.dart';
import 'listen_modes.dart';
import 'listen_options.dart';
import 'listen_storage_footer.dart';
import 'listen_selection.dart';
import 'listen_surah_tile.dart';
import 'playlists_section.dart';
import 'recitation_picker_sheet.dart';

/// The Listen tab body: where to go on from (or what plays now), the reading
/// and reciter, a few quick starts and the surahs. It has no app bar of its
/// own, the shell supplies the chrome.
///
/// Tapping a surah plays it at once with the current reciter, never opening a
/// second screen first.
class ListenPage extends ConsumerStatefulWidget {
  /// Creates the Listen page.
  const ListenPage({super.key});

  @override
  ConsumerState<ListenPage> createState() => _ListenPageState();
}

class _ListenPageState extends ConsumerState<ListenPage> {
  final TextEditingController _search = TextEditingController();
  final GlobalKey _head = GlobalKey();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Tells the shell whether the head card is scrolled out of view.
  void _reportHead(ScrollMetrics metrics, int depth) {
    if (depth != 0 || metrics.axis != Axis.vertical) return;
    final card = _head.currentContext?.findRenderObject() as RenderBox?;
    if (card == null || !card.hasSize) return;
    // The card starts a page edge under the top inset (the app bar's).
    ref
        .read(listenHeadHiddenProvider.notifier)
        .report(
          hidden: metrics.pixels >= AppTokens.pageEdge + card.size.height,
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final padding = pagePadding(context);
    final searcher = ref.watch(indexSearcherProvider);
    final data = searcher.value;
    final side = EdgeInsetsDirectional.only(
      start: padding.start,
      end: padding.end,
    );
    final Widget list;
    if (searcher.hasError && data == null) {
      list = SliverToBoxAdapter(
        child: Padding(
          padding: side,
          child: EmptyState(
            icon: Icons.error_outline,
            title: l10n.indexLoadError,
            message: '',
            actionLabel: l10n.retry,
            onAction: () => ref.invalidate(quranMetadataProvider),
          ),
        ),
      );
    } else if (data == null) {
      list = const SliverToBoxAdapter(
        child: AppLate(
          child: Padding(
            padding: EdgeInsetsDirectional.all(AppTokens.spaceLarge),
            child: Center(child: CircularProgressIndicator.adaptive()),
          ),
        ),
      );
    } else {
      final List<Surah> surahs = data.surahs(_search.text);
      list = surahs.isEmpty
          ? SliverToBoxAdapter(
              child: Padding(
                padding: side,
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(
                    AppTokens.spaceLarge,
                  ),
                  child: Text(
                    l10n.listenNoMatch,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ),
            )
          : SliverPadding(
              padding: side,
              sliver: SliverList.separated(
                itemCount: surahs.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppTokens.spaceSmall),
                itemBuilder: (context, i) => ListenSurahTile(
                  key: ValueKey(surahs[i].number),
                  surah: surahs[i],
                ),
              ),
            );
    }
    final picking = ref.watch(
      listenSelectionProvider.select((picked) => picked != null),
    );
    // The system back button leaves picking before it leaves the page.
    return PopScope(
      canPop: !picking,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ref.read(listenSelectionProvider.notifier).clear();
      },
      child: _content(padding, list, l10n, picking: picking),
    );
  }

  Widget _watchScroll(Widget scrollView) =>
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) {
          _reportHead(n.metrics, n.depth);
          return false;
        },
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (n) {
            _reportHead(n.metrics, n.depth);
            return false;
          },
          child: scrollView,
        ),
      );

  Widget _content(
    EdgeInsetsDirectional padding,
    Widget list,
    AppLocalizations l10n, {
    required bool picking,
  }) {
    return ContentContainer(
      child: Stack(
        children: [
          _watchScroll(
            CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    padding.start,
                    padding.top,
                    padding.end,
                    0,
                  ),
                  sliver: ListenHeadSliver(
                    child: KeyedSubtree(
                      key: _head,
                      child: const ListenHeadCard(),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsetsDirectional.only(
                    start: padding.start,
                    end: padding.end,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      const SizedBox(height: AppTokens.spaceMedium),
                      const ListenQuickModes(),
                      const SizedBox(height: AppTokens.spaceMedium),
                      const ListenOptionsRow(),
                      const SizedBox(height: AppTokens.spaceMedium),
                      const _ReciterRow(),
                      const SizedBox(height: AppTokens.spaceSection),
                      AppSectionHeader(title: l10n.listenQuickTitle),
                      const _QuickStarts(),
                      const SizedBox(height: AppTokens.spaceSection),
                      if (ref
                          .watch(featuresProvider)
                          .has(AppFeature.playlists)) ...[
                        const PlaylistsSection(),
                        const SizedBox(height: AppTokens.spaceMedium),
                      ],
                      if (ref
                          .watch(featuresProvider)
                          .has(AppFeature.recitationDownloads))
                        const DownloadsTile(),
                      const SizedBox(height: AppTokens.spaceSection),
                      const _SurahsHeading(),
                      MRETextField(
                        controller: _search,
                        hintText: l10n.listenSearchHint,
                        prefixIcon: const Icon(Icons.search),
                        showClearButton: true,
                        textInputAction: TextInputAction.search,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: AppTokens.spaceMedium),
                    ]),
                  ),
                ),
                list,
                SliverPadding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    padding.start,
                    AppTokens.spaceLarge,
                    padding.end,
                    padding.bottom +
                        AppTokens.pageEdge +
                        // The last rows scroll clear of the selection bar.
                        (picking ? AppTokens.selectionBarRoom : 0),
                  ),
                  sliver: const SliverToBoxAdapter(
                    child: ListenStorageFooter(),
                  ),
                ),
              ],
            ),
          ),
          // Floats over the bottom while surahs are picked.
          PositionedDirectional(
            bottom: padding.bottom,
            start: padding.start,
            end: padding.end,
            child: const ListenSelectionBar(),
          ),
        ],
      ),
    );
  }
}

/// The surahs' heading with «تحديد», so picking several is seen and not only
/// found by a long press.
class _SurahsHeading extends ConsumerWidget {
  const _SurahsHeading();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final features = ref.watch(featuresProvider);
    final picking = ref.watch(
      listenSelectionProvider.select((picked) => picked != null),
    );
    final selection = ref.read(listenSelectionProvider.notifier);
    return Row(
      children: [
        Expanded(child: AppSectionHeader(title: l10n.listenSurahsTitle)),
        if (features.has(AppFeature.playlists) ||
            features.has(AppFeature.recitationDownloads))
          TextButton.icon(
            key: const ValueKey('listen-select'),
            style: TextButton.styleFrom(
              minimumSize: const Size(0, AppTokens.minTarget),
            ),
            onPressed: picking ? selection.clear : selection.start,
            icon: Icon(picking ? Icons.close_rounded : Icons.checklist_rounded),
            label: Text(picking ? l10n.playlistCancel : l10n.playlistSelect),
          ),
      ],
    );
  }
}

/// The reading and the reciter as one row that opens the picker.
class _ReciterRow extends ConsumerWidget {
  const _ReciterRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final reciter = ref.watch(currentReciterProvider).name(language);
    final reading = ref.watch(listeningQiraaProvider).name(language);
    return Semantics(
      button: true,
      label: l10n.listenReadingLabel(reading, reciter),
      excludeSemantics: true,
      onTap: () => showReciterPicker(context),
      child: AppTileCard(
        title: reciter,
        subtitle: reading,
        icon: Icons.record_voice_over_rounded,
        trailing: const Icon(Icons.arrow_drop_down_rounded),
        onTap: () => showReciterPicker(context),
      ),
    );
  }
}

/// What a quick start plays.
enum _Quick { beginning, mulk, kahf, kursi }

/// Big buttons that start something at once with the current reciter.
class _QuickStarts extends ConsumerWidget {
  const _QuickStarts();

  /// Surah numbers of the named quick starts.
  static const int _mulk = 67;
  static const int _kahf = 18;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final metadata = ref.watch(quranMetadataProvider).value;
    String surah(int n) =>
        l10n.listenQuickSurah(metadata?.surahs[n - 1].nameIn(language) ?? '$n');
    final controller = ref.read(recitationControllerProvider.notifier);
    final tiles = <(_Quick, String, IconData, VoidCallback)>[
      (
        _Quick.beginning,
        l10n.listenQuickBeginning,
        Icons.first_page_rounded,
        () => controller.playSurah(1),
      ),
      (
        _Quick.mulk,
        surah(_mulk),
        Icons.nights_stay_outlined,
        () => controller.playSurah(_mulk),
      ),
      (
        _Quick.kahf,
        surah(_kahf),
        Icons.auto_stories_outlined,
        () => controller.playSurah(_kahf),
      ),
      (
        _Quick.kursi,
        l10n.listenQuickKursi,
        Icons.shield_moon_outlined,
        // Hafs numbering: the clips' own, whatever the Mushaf's edition.
        () => controller.playHafsAyah(2, 255),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        // Two across on a phone, four on a wider window.
        final columns =
            WindowSize.fromWidth(constraints.maxWidth) == WindowSize.compact
            ? 2
            : 4;
        final width =
            (constraints.maxWidth - AppTokens.spaceSmall * (columns - 1)) /
            columns;
        return Wrap(
          spacing: AppTokens.spaceSmall,
          runSpacing: AppTokens.spaceSmall,
          children: [
            for (final (kind, label, icon, onTap) in tiles)
              SizedBox(
                width: width,
                child: _QuickTile(
                  key: ValueKey(kind),
                  label: label,
                  icon: icon,
                  onTap: onTap,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: context.l10n.listenQuickLabel(label),
      excludeSemantics: true,
      onTap: onTap,
      child: AppCard(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppTokens.spaceMedium,
          vertical: AppTokens.spaceMedium,
        ),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppTokens.playButton),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(height: AppTokens.spaceSmall),
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
