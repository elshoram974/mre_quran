import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';

import '../../../core/assets/app_assets.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/quran_colors.dart';
import '../../../core/widgets/app_progress_ring.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/domain/ayah_texts.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../recitation/data/reciters_catalogue.dart';
import '../../recitation/presentation/recitation_storage_format.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/application/settings_provider.dart';
import '../../settings/domain/app_settings.dart';
import '../application/ayah_video_providers.dart';
import '../application/video_editor.dart';
import '../application/video_favourites.dart';
import '../application/video_matches.dart';
import '../domain/ayah_video.dart';
import '../domain/video_background.dart';
import 'video_background_adjust.dart';
import 'video_own_clips.dart';
import 'video_viewer_page.dart';
import 'video_words.dart';

/// How wide a background's tile is.
const double _tileWidth = 96;

/// How tall it is for each unit of width, as a phone's screen.
const double _tileShape = 16 / 9;

/// Chooses what is behind the ayahs: what suits them first, then all of them
/// by section, or a picture or film of the person's own.
class VideoBackgroundTab extends ConsumerStatefulWidget {
  /// Creates the tab of [start]'s [design].
  const VideoBackgroundTab({
    super.key,
    required this.start,
    required this.design,
  });

  /// The editor.
  final VideoStart start;

  /// The video now.
  final AyahVideoDesign design;

  @override
  ConsumerState<VideoBackgroundTab> createState() => _VideoBackgroundTabState();
}

enum _Part { choose, adjust }

class _VideoBackgroundTabState extends ConsumerState<VideoBackgroundTab> {
  _Part _part = _Part.choose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final start = widget.start;
    final design = widget.design;
    final editor = ref.read(videoEditorProvider(start).notifier);
    final matches =
        ref
            .watch(
              videoMatchesProvider((
                editionId: design.editionId,
                range: design.range,
              )),
            )
            .value ??
        const [];
    final all = ref.watch(videoBackgroundsProvider).value ?? const [];
    // What suits nothing in particular: one of each section.
    final shown = matches.isNotEmpty
        ? matches
        : [
            for (final section in VideoSection.values)
              ...all.where((b) => b.section == section).take(1),
          ];
    final chosen = switch (design.scene) {
      OfferedScene(:final id) => id,
      OwnScene() || MushafScene() => null,
    };
    final mushaf = design.scene is MushafScene;
    final text = ref.watch(editionTextsProvider(MushafEditions.hafs)).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A page of the Mushaf is read as it is: nothing of it to adjust.
        if (!mushaf) ...[
          AppSegmentedControl<_Part>(
            segments: {
              _Part.choose: l10n.videoBackgroundChoose,
              _Part.adjust: l10n.videoBackgroundAdjust,
            },
            value: _part,
            onChanged: (part) => setState(() => _part = part),
          ),
          const SizedBox(height: AppTokens.spaceMedium),
        ],
        if (_part == _Part.adjust && !mushaf)
          VideoBackgroundAdjust(start: start, design: design)
        else
          ..._choosing(context, editor, matches, shown, all, chosen, text),
      ],
    );
  }

  /// Puts the ayahs on their printed page, in the app's colours as they are
  /// now.
  void _chooseMushaf(
    BuildContext context,
    VideoEditor editor,
    List<VideoBackground> all,
  ) {
    final colors = QuranColors.of(context);
    final frame = ref.read(settingsProvider).value?.surahFrame;
    editor.change(
      (d) => overScene(
        d,
        MushafScene(
          paper: colors.paper.toARGB32(),
          ink: colors.ink.toARGB32(),
          accent: colors.ayahNumber.toARGB32(),
          highlight: colors.highlight.toARGB32(),
          frame: (frame ?? SurahFrameStyle.cartouche).name,
        ),
        all,
      ),
    );
  }

  List<Widget> _choosing(
    BuildContext context,
    VideoEditor editor,
    List<VideoBackground> matches,
    List<VideoBackground> shown,
    List<VideoBackground> all,
    String? chosen,
    AyahTexts? text,
  ) {
    final l10n = context.l10n;
    final start = widget.start;
    final design = widget.design;
    void choose(String id) =>
        editor.change((d) => overScene(d, OfferedScene(id), all));
    final suits = chosen == null
        ? const <Never>[]
        : suggestionsOf(chosen).take(3).toList();
    return [
      Row(
        children: [
          Expanded(
            child: AppSectionHeader(
              title: matches.isNotEmpty ? l10n.videoFits : l10n.videoFitsNone,
            ),
          ),
          TextButton(
            onPressed: () async {
              final id = await showVideoBackgrounds(context, chosen: chosen);
              if (id != null) choose(id);
            },
            child: Text(l10n.videoAllBackgrounds),
          ),
        ],
      ),
      SizedBox(
        height: _tileWidth * _tileShape,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          // The Mushaf's own page stands first, before the backgrounds.
          itemCount: shown.length + 1,
          separatorBuilder: (_, _) =>
              const SizedBox(width: AppTokens.spaceSmall),
          itemBuilder: (context, i) => SizedBox(
            width: _tileWidth,
            child: i == 0
                ? _MushafTile(
                    chosen: design.scene is MushafScene,
                    onTap: () => _chooseMushaf(context, editor, all),
                  )
                : VideoBackgroundTile(
                    background: shown[i - 1],
                    number: _numberOf(all, shown[i - 1]),
                    chosen: shown[i - 1].id == chosen,
                    onTap: () => choose(shown[i - 1].id),
                  ),
          ),
        ),
      ),
      if (design.scene is MushafScene) ...[
        const SizedBox(height: AppTokens.spaceSmall),
        Text(
          l10n.videoMushafHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
      const SizedBox(height: AppTokens.spaceMedium),
      if (design.scene case OwnScene(:final clips))
        VideoOwnClips(start: start, clips: clips)
      else
        AppTileCard(
          key: const ValueKey('videoOwn'),
          icon: Icons.add_photo_alternate_outlined,
          title: l10n.videoOwn,
          onTap: () => addOwnClips(context, ref, start),
        ),
      if (suits.isNotEmpty && text != null) ...[
        const SizedBox(height: AppTokens.spaceMedium),
        AppSectionHeader(title: l10n.videoFitsAyahs),
        for (final suggestion in suits) ...[
          AppTileCard(
            title: videoRangeText(
              context,
              ref,
              text.metadata,
              AyahRange(
                AyahRef(suggestion.surah, suggestion.first),
                AyahRef(suggestion.surah, suggestion.last),
              ),
            ),
            subtitle: RecitersCatalogue.byId(suggestion.reciterId)!
                .name(l10n.localeName),
            footer: Text(
              text.display(AyahRef(suggestion.surah, suggestion.first)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.rtl,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontFamily: text.fontFamily),
            ),
            onTap: () => editor.suggest(suggestion),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
        ],
      ],
    ];
  }
}

/// The Mushaf itself in place of a background: its page as the reader shows
/// it.
class _MushafTile extends StatelessWidget {
  const _MushafTile({required this.chosen, required this.onTap});

  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = QuranColors.of(context);
    return Semantics(
      button: true,
      selected: chosen,
      label: l10n.videoMushaf,
      hint: l10n.videoMushafHint,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        key: const ValueKey('videoMushaf'),
        color: colors.paper,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusField),
          side: chosen
              ? BorderSide(
                  color: scheme.primary,
                  width: AppTokens.barProgressHeight,
                )
              : BorderSide(color: scheme.outlineVariant),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.all(AppTokens.tagGap),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppTokens.spaceSmall,
              children: [
                Icon(
                  chosen ? Icons.check_circle_rounded : Icons.menu_book_rounded,
                  size: AppTokens.iconMedium,
                  color: colors.ayahNumber,
                ),
                Text(
                  l10n.videoMushaf,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

int _numberOf(List<VideoBackground> all, VideoBackground background) =>
    all
        .where((b) => b.section == background.section)
        .toList()
        .indexOf(background) +
    1;

/// Opens every background, by section, and gives the id of the one chosen.
Future<String?> showVideoBackgrounds(
  BuildContext context, {
  required String? chosen,
}) => AppSheet.showFilling<String>(
  context: context,
  builder: (context, scroll) => _Backgrounds(scroll: scroll, chosen: chosen),
);

class _Backgrounds extends ConsumerWidget {
  const _Backgrounds({required this.scroll, required this.chosen});

  final ScrollController scroll;
  final String? chosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(videoBackgroundsProvider).value ?? const [];
    final marked =
        ref.watch(favouriteBackgroundsProvider).value ?? const <String>[];
    final favourites = [
      for (final id in marked) ...all.where((b) => b.id == id),
    ];
    // Watched one after the other, from [id]; one taken there closes the list.
    Future<void> watch(String id) async {
      final taken = await watchVideos(context, backgroundId: id);
      if (taken != null && context.mounted) Navigator.of(context).pop(taken);
    }

    const gutter = EdgeInsetsDirectional.symmetric(
      horizontal: AppTokens.gutterCompact,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetDragArea(
          child: Padding(
            padding: gutter,
            child: AppSheetTitle(
              context.l10n.videoAllBackgrounds,
              icon: Icons.landscape_outlined,
            ),
          ),
        ),
        if (all.isNotEmpty)
          Padding(
            padding: gutter.add(
              const EdgeInsetsDirectional.only(top: AppTokens.spaceSmall),
            ),
            child: AppTileCard(
              key: const ValueKey('videoBrowse'),
              icon: Icons.play_circle_outline_rounded,
              title: context.l10n.videoBrowse,
              onTap: () => watch(chosen ?? all.first.id),
            ),
          ),
        // Where those downloaded are kept, used and deleted.
        if (ref.watch(downloadedBackgroundsProvider).value?.ids.isNotEmpty ??
            false)
          Padding(
            padding: gutter,
            child: TextButton.icon(
              key: const ValueKey('videoStorageLink'),
              onPressed: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                unawaited(router.push(AppRoute.recitationStorageVideos.path));
              },
              icon: const Icon(Icons.folder_open_outlined),
              label: Text(context.l10n.recStorageLink),
            ),
          ),
        Expanded(
          child: CustomScrollView(
            controller: scroll,
            slivers: [
              for (final (title, group) in [
                if (favourites.isNotEmpty)
                  (context.l10n.videoFavourites, favourites),
                for (final section in VideoSection.values)
                  (
                    context.sectionName(section),
                    all.where((b) => b.section == section).toList(),
                  ),
              ]) ...[
                SliverPadding(
                  padding: gutter,
                  sliver: SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        top: AppTokens.spaceLarge,
                      ),
                      child: AppSectionHeader(title: title),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: gutter,
                  sliver: SliverGrid.extent(
                    maxCrossAxisExtent: _tileWidth * 1.5,
                    mainAxisSpacing: AppTokens.spaceSmall,
                    crossAxisSpacing: AppTokens.spaceSmall,
                    childAspectRatio: 1 / _tileShape,
                    children: [
                      for (final background in group)
                        VideoBackgroundTile(
                          background: background,
                          number: _numberOf(all, background),
                          chosen: background.id == chosen,
                          onTap: () => Navigator.of(context).pop(background.id),
                          onLongPress: () => watch(background.id),
                        ),
                    ],
                  ),
                ),
              ],
              SliverPadding(
                padding: EdgeInsetsDirectional.only(
                  bottom:
                      MediaQuery.paddingOf(context).bottom +
                      AppTokens.spaceLarge,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One background: its still, whether it is chosen, and what it takes to
/// download when it is not on the phone.
class VideoBackgroundTile extends ConsumerWidget {
  /// Creates the tile of [background], the [number]th of its section.
  const VideoBackgroundTile({
    super.key,
    required this.background,
    required this.number,
    required this.chosen,
    required this.onTap,
    this.onLongPress,
  });

  /// The background.
  final VideoBackground background;

  /// Its place in its section, from 1.
  final int number;

  /// Whether the video has it.
  final bool chosen;

  /// Chooses it.
  final VoidCallback onTap;

  /// Watches it.
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final here =
        background.shipped ||
        (ref
                .watch(downloadedBackgroundsProvider)
                .value
                ?.ids
                .contains(background.id) ??
            false);
    final progress = ref.watch(backgroundProgressProvider(background.id));
    final size = formatStorageSize(l10n, background.bytes, digits);
    final radius = BorderRadius.circular(AppTokens.radiusField);
    return Semantics(
      button: true,
      selected: chosen,
      label: l10n.videoBackgroundName(
        context.sectionName(background.section),
        digits('$number'),
      ),
      value: here ? null : size,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: chosen
              ? BorderSide(
                  color: scheme.primary,
                  width: AppTokens.barProgressHeight,
                )
              : BorderSide.none,
        ),
        child: Ink.image(
          image: AssetImage(AppAssets.videoStill(background.id)),
          fit: BoxFit.cover,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            child: Padding(
              padding: const EdgeInsetsDirectional.all(AppTokens.tagGap),
              child: Align(
                alignment: AlignmentDirectional.topStart,
                child: progress != null
                    ? AppProgressRing(
                        value: progress,
                        size: AppTokens.iconMedium,
                      )
                    : chosen
                    ? CircleAvatar(
                        radius: AppTokens.iconMedium / 2,
                        backgroundColor: scheme.primary,
                        child: Icon(
                          Icons.check_rounded,
                          size: AppTokens.pageEdge,
                          color: scheme.onPrimary,
                        ),
                      )
                    : here
                    ? null
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppPalette.videoShade.withValues(
                            alpha: AppTokens.inertOpacity,
                          ),
                          borderRadius: radius,
                        ),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppTokens.tagGap,
                            vertical: AppTokens.spaceHairline,
                          ),
                          child: Text(
                            size,
                            maxLines: 1,
                            textScaler: TextScaler.noScaling,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppPalette.videoInk,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
