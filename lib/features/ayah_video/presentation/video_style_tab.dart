import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_group_card.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_switch_tile.dart';
import '../../../core/widgets/text_size_slider.dart';

import '../../settings/application/digits_provider.dart';
import '../application/video_editor.dart';
import '../domain/ayah_video.dart';
import '../domain/video_filter.dart';
import '../domain/video_shape.dart';
import '../domain/video_view.dart';
import 'video_colour_picker.dart';
import 'video_framed.dart';

/// Chooses how the video looks and what is written under the ayahs.
class VideoStyleTab extends ConsumerStatefulWidget {
  /// Creates the tab of [start]'s [design].
  const VideoStyleTab({super.key, required this.start, required this.design});

  /// The editor.
  final VideoStart start;

  /// The video now.
  final AyahVideoDesign design;

  @override
  ConsumerState<VideoStyleTab> createState() => _VideoStyleTabState();
}

class _VideoStyleTabState extends ConsumerState<VideoStyleTab> {
  void _change(AyahVideoDesign Function(AyahVideoDesign) change) =>
      ref.read(videoEditorProvider(widget.start).notifier).change(change);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final design = widget.design;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final (smallest, largest) = AyahVideoDesign.textScales;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(title: l10n.videoShapeTitle),
        Wrap(
          spacing: AppTokens.spaceSmall,
          runSpacing: AppTokens.spaceSmall,
          children: [
            for (final shape in VideoShape.values)
              ChoiceChip(
                key: ValueKey('videoShape-${shape.name}'),
                avatar: design.shape == shape ? null : _ShapeIcon(shape),
                label: Text(l10n.videoShape(shape.name)),
                selected: design.shape == shape,
                onSelected: (_) => _change((d) => d.copyWith(shape: shape)),
              ),
          ],
        ),
        const SizedBox(height: AppTokens.spaceMedium),
        AppSectionHeader(title: l10n.videoBorderTitle),
        Wrap(
          spacing: AppTokens.spaceSmall,
          runSpacing: AppTokens.spaceSmall,
          children: [
            for (final border in VideoBorder.values)
              ChoiceChip(
                key: ValueKey('videoBorder-${border.name}'),
                avatar: design.border == border
                    ? null
                    : switch (borderColour(border, design.borderColour)) {
                        final Color colour => _Dot(colour),
                        null => Icon(switch (border) {
                          VideoBorder.whole => Icons.fit_screen_outlined,
                          VideoBorder.glass => Icons.blur_on_rounded,
                          _ => Icons.crop_free_rounded,
                        }),
                      },
                label: Text(l10n.videoBorder(border.name)),
                selected: design.border == border,
                onSelected: (_) => _change((d) => d.copyWith(border: border)),
              ),
          ],
        ),
        if (design.border == VideoBorder.custom)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              top: AppTokens.spaceMedium,
            ),
            child: VideoColourPicker(
              colour: design.borderColour,
              onChanged: (colour) =>
                  _change((d) => d.copyWith(borderColour: colour)),
            ),
          ),
        if (design.border.isFrame)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              top: AppTokens.spaceMedium,
            ),
            child: TextSizeSlider(
              title: l10n.videoInner,
              value: design.inner,
              min: VideoFrames.inners.$1,
              max: VideoFrames.inners.$2,
              formatDigits: digits,
              lessIcon: Icons.photo_size_select_small_rounded,
              moreIcon: Icons.photo_size_select_large_rounded,
              onChanged: (inner) => _change((d) => d.copyWith(inner: inner)),
              onChangeEnd: (inner) => _change((d) => d.copyWith(inner: inner)),
            ),
          ),
        // Square at one end, and as round as they may be at the other: of
        // what is inside a frame, or of the video itself with none.
        if (design.border != VideoBorder.whole) ...[
          Text(l10n.videoCorner, style: Theme.of(context).textTheme.titleSmall),
          Row(
            children: [
              const Icon(Icons.crop_square_rounded, size: 20),
              Expanded(
                child: Slider.adaptive(
                  key: const ValueKey('videoCorner'),
                  value: design.framing.corner,
                  max: VideoFrames.roundest,
                  semanticFormatterCallback: (corner) =>
                      '${l10n.videoCorner} ${digits('${(corner / VideoFrames.roundest * 100).round()}')}',
                  onChanged: (corner) => _change(
                    (d) => d.border.isFrame
                        ? d.copyWith(corner: corner)
                        : d.copyWith(edge: corner),
                  ),
                ),
              ),
              const Icon(Icons.circle_outlined, size: 20),
            ],
          ),
        ],
        const SizedBox(height: AppTokens.spaceMedium),
        AppSectionHeader(title: l10n.videoFilterTitle),
        Wrap(
          spacing: AppTokens.spaceSmall,
          runSpacing: AppTokens.spaceSmall,
          children: [
            for (final filter in VideoFilter.values)
              ChoiceChip(
                key: ValueKey('videoFilter-${filter.name}'),
                label: Text(l10n.videoFilter(filter.name)),
                selected: design.filter == filter,
                onSelected: (_) => _change((d) => d.copyWith(filter: filter)),
              ),
          ],
        ),
        const SizedBox(height: AppTokens.spaceMedium),
        Text(l10n.videoMoveHint, style: Theme.of(context).textTheme.bodySmall),
        // One of the person's own is enlarged from its own sheet.
        if (design.scene case OfferedScene(:final view))
          Row(
            children: [
              const Icon(Icons.zoom_out_rounded, size: 20),
              Expanded(
                child: Slider.adaptive(
                  key: const ValueKey('videoZoom'),
                  value: view.zoom,
                  min: 1,
                  max: VideoView.most,
                  onChanged: (zoom) => _change(
                    (d) => d.copyWith(
                      scene: d.scene.viewed(
                        0,
                        VideoView(zoom: zoom, x: view.x, y: view.y),
                      ),
                    ),
                  ),
                ),
              ),
              const Icon(Icons.zoom_in_rounded, size: 20),
            ],
          ),
        const SizedBox(height: AppTokens.spaceLarge),
        AppGroupCard(
          children: [
            AppSwitchTile(
              value: design.showReciter,
              title: l10n.videoShowReciter,
              onChanged: (on) => _change((d) => d.copyWith(showReciter: on)),
            ),
            AppSwitchTile(
              value: design.showApp,
              title: l10n.videoShowApp,
              onChanged: (on) => _change((d) => d.copyWith(showApp: on)),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.spaceLarge),
        AppSectionHeader(title: l10n.videoInkTitle),
        Wrap(
          spacing: AppTokens.spaceSmall,
          runSpacing: AppTokens.spaceSmall,
          children: [
            for (final ink in VideoInk.values)
              ChoiceChip(
                avatar: design.ink == ink
                    ? null
                    : _Dot(AppPalette.videoInks[ink.index]),
                label: Text(l10n.videoInk(ink.name)),
                selected: design.ink == ink,
                onSelected: (_) => _change((d) => d.copyWith(ink: ink)),
              ),
          ],
        ),
        const SizedBox(height: AppTokens.spaceMedium),
        TextSizeSlider(
          title: l10n.videoTextSize,
          value: design.textScale,
          min: smallest,
          max: largest,
          formatDigits: digits,
          onChangeEnd: (size) => _change((d) => d.copyWith(textScale: size)),
        ),
        Text(
          l10n.videoWordsPlace,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Row(
          children: [
            const Icon(Icons.vertical_align_top_rounded, size: 20),
            Expanded(
              child: Slider.adaptive(
                key: const ValueKey('videoWordsPlace'),
                value: design.wordsPlace,
                min: -1,
                divisions: 10,
                onChanged: (place) =>
                    _change((d) => d.copyWith(wordsPlace: place)),
              ),
            ),
            const Icon(Icons.vertical_align_bottom_rounded, size: 20),
          ],
        ),
        TextSizeSlider(
          title: l10n.videoShade,
          value: design.shade,
          min: 0,
          max: 2,
          formatDigits: digits,
          onChangeEnd: (shade) => _change((d) => d.copyWith(shade: shade)),
        ),
        if (!design.looksAsSet)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('videoLookReset'),
              onPressed: () => _change((d) => d.asSet()),
              icon: const Icon(Icons.restart_alt_rounded),
              label: Text(l10n.videoLookReset),
            ),
          ),
      ],
    );
  }
}

/// A colour to choose, ringed so that white shows on a light chip.
class _Dot extends StatelessWidget {
  const _Dot(this.colour);

  final Color colour;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    backgroundColor: Theme.of(context).colorScheme.outline,
    child: Padding(
      padding: const EdgeInsetsDirectional.all(1),
      child: CircleAvatar(backgroundColor: colour),
    ),
  );
}

/// A small frame in a video's proportions.
class _ShapeIcon extends StatelessWidget {
  const _ShapeIcon(this.shape);

  final VideoShape shape;

  @override
  Widget build(BuildContext context) => Center(
    child: AspectRatio(
      aspectRatio: shape.aspectRatio,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          borderRadius: BorderRadius.circular(AppTokens.spaceHairline),
        ),
      ),
    ),
  );
}
