import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/assets/app_assets.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_progress_ring.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../mushaf/domain/mushaf_edition.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../recitation/data/reciters_catalogue.dart';
import '../../recitation/presentation/recitation_storage_format.dart';
import '../../settings/application/digits_provider.dart';
import '../application/ayah_video_providers.dart';
import '../application/video_editor.dart';
import '../application/video_matches.dart';
import '../data/own_scene_picker.dart';
import '../domain/ayah_video.dart';
import '../domain/video_background.dart';
import 'video_words.dart';

/// How wide a background's tile is.
const double _tileWidth = 96;

/// How tall it is for each unit of width, as a phone's screen.
const double _tileShape = 16 / 9;

/// Chooses what is behind the ayahs: what suits them first, then all of them
/// by section, or a picture or film of the person's own.
class VideoBackgroundTab extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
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
      OwnScene() => null,
    };
    void choose(String id) =>
        editor.change((d) => d.copyWith(scene: OfferedScene(id)));
    final suits = chosen == null
        ? const <Never>[]
        : suggestionsOf(chosen).take(3).toList();
    final text = ref.watch(editionTextsProvider(MushafEditions.hafs)).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
            itemCount: shown.length,
            separatorBuilder: (_, _) =>
                const SizedBox(width: AppTokens.spaceSmall),
            itemBuilder: (context, i) => SizedBox(
              width: _tileWidth,
              child: VideoBackgroundTile(
                background: shown[i],
                number: _numberOf(all, shown[i]),
                chosen: shown[i].id == chosen,
                onTap: () => choose(shown[i].id),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppTokens.spaceMedium),
        AppTileCard(
          key: const ValueKey('videoOwn'),
          icon: Icons.add_photo_alternate_outlined,
          title: l10n.videoOwn,
          subtitle: chosen == null ? l10n.videoOwnChosen : null,
          onTap: () async {
            final own = await ref.read(ownScenePickerProvider)();
            if (own != null) editor.change((d) => d.copyWith(scene: own));
          },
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
      ],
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
        Expanded(
          child: CustomScrollView(
            controller: scroll,
            slivers: [
              for (final section in VideoSection.values) ...[
                SliverPadding(
                  padding: gutter,
                  sliver: SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        top: AppTokens.spaceLarge,
                      ),
                      child: AppSectionHeader(
                        title: context.sectionName(section),
                      ),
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
                      for (final (i, background)
                          in all.where((b) => b.section == section).indexed)
                        VideoBackgroundTile(
                          background: background,
                          number: i + 1,
                          chosen: background.id == chosen,
                          onTap: () => Navigator.of(context).pop(background.id),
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
  });

  /// The background.
  final VideoBackground background;

  /// Its place in its section, from 1.
  final int number;

  /// Whether the video has it.
  final bool chosen;

  /// Chooses it.
  final VoidCallback onTap;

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
