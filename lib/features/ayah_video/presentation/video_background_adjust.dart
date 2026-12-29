import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/text_size_slider.dart';
import '../../settings/application/digits_provider.dart';
import '../application/video_editor.dart';
import '../domain/ayah_video.dart';
import '../domain/video_filter.dart';
import '../domain/video_view.dart';

/// Changes the background that was chosen: its colours, how dark it is under
/// the words, and how much of it is seen.
class VideoBackgroundAdjust extends ConsumerWidget {
  /// Creates the controls of [start]'s [design].
  const VideoBackgroundAdjust({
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
    final theme = Theme.of(context);
    final digits = ref.watch(displayDigitsFormatterProvider);
    void change(AyahVideoDesign Function(AyahVideoDesign) change) =>
        ref.read(videoEditorProvider(start).notifier).change(change);
    final adjust = design.adjust;
    Widget turned(
      String key,
      String title,
      double value,
      VideoAdjust Function(double value) with_,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
            Text(
              digits('${value > 0 ? '+' : ''}${(value * 100).round()}'),
              textDirection: TextDirection.ltr,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Slider.adaptive(
          key: ValueKey(key),
          value: value,
          min: -1,
          divisions: 40,
          semanticFormatterCallback: (v) =>
              '$title ${digits('${(v * 100).round()}')}',
          onChanged: (v) => change((d) => d.copyWith(adjust: with_(v))),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                onSelected: (_) => change((d) => d.copyWith(filter: filter)),
              ),
          ],
        ),
        const SizedBox(height: AppTokens.spaceMedium),
        turned(
          'videoBrightness',
          l10n.videoBrightness,
          adjust.brightness,
          (v) => (
            brightness: v,
            contrast: adjust.contrast,
            saturation: adjust.saturation,
          ),
        ),
        turned(
          'videoContrast',
          l10n.videoContrast,
          adjust.contrast,
          (v) => (
            brightness: adjust.brightness,
            contrast: v,
            saturation: adjust.saturation,
          ),
        ),
        turned(
          'videoSaturation',
          l10n.videoSaturation,
          adjust.saturation,
          (v) => (
            brightness: adjust.brightness,
            contrast: adjust.contrast,
            saturation: v,
          ),
        ),
        TextSizeSlider(
          title: l10n.videoShade,
          value: design.shade,
          min: 0,
          max: 2,
          formatDigits: digits,
          lessIcon: Icons.wb_sunny_rounded,
          moreIcon: Icons.nights_stay_outlined,
          onChangeEnd: (shade) => change((d) => d.copyWith(shade: shade)),
        ),
        // One of the person's own is enlarged from its own sheet.
        if (design.scene case OfferedScene(:final view)) ...[
          Text(l10n.videoZoom, style: theme.textTheme.titleSmall),
          Row(
            children: [
              const Icon(Icons.zoom_out_rounded, size: 20),
              Expanded(
                child: Slider.adaptive(
                  key: const ValueKey('videoZoom'),
                  value: view.zoom,
                  min: 1,
                  max: VideoView.most,
                  onChanged: (zoom) => change(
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
        ],
        Text(l10n.videoMoveHint, style: theme.textTheme.bodySmall),
        if (adjust != noAdjust ||
            design.filter != VideoFilter.none ||
            design.shade != 1 ||
            design.scene.unmoved != design.scene)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('videoBackgroundReset'),
              onPressed: () => change(
                (d) => d.copyWith(
                  adjust: noAdjust,
                  filter: VideoFilter.none,
                  shade: 1,
                  scene: d.scene.unmoved,
                ),
              ),
              icon: const Icon(Icons.restart_alt_rounded),
              label: Text(l10n.videoLookReset),
            ),
          ),
      ],
    );
  }
}
