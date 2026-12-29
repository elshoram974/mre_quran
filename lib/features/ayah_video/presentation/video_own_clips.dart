import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../settings/application/digits_provider.dart';
import '../application/video_editor.dart';
import '../application/video_matches.dart';
import '../application/ayah_video_providers.dart';
import '../data/own_scene_picker.dart';
import '../domain/ayah_video.dart';
import '../domain/own_clip.dart';
import '../domain/video_view.dart';
import 'video_framed.dart';
import 'video_preview.dart';
import 'video_words.dart';

/// The person's own pictures and films: in the order they are shown, each
/// opening to be cut, moved or taken out, and more of them added.
class VideoOwnClips extends ConsumerWidget {
  /// Creates the strip of [start]'s [clips].
  const VideoOwnClips({super.key, required this.start, required this.clips});

  /// The editor.
  final VideoStart start;

  /// The clips now.
  final List<OwnClip> clips;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final full = clips.length >= OwnClip.most;
    const width = AppTokens.videoClipWidth;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(title: l10n.videoOwnChosen),
        SizedBox(
          height: AppTokens.videoClipHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: clips.length + (full ? 0 : 1),
            separatorBuilder: (_, _) =>
                const SizedBox(width: AppTokens.spaceSmall),
            itemBuilder: (context, i) => SizedBox(
              width: width,
              child: i == clips.length
                  ? _Add(onTap: () => addOwnClips(context, ref, start))
                  : _Clip(
                      key: ValueKey('videoClip-$i'),
                      clip: clips[i],
                      number: i + 1,
                      onTap: () => showClipSheet(context, start, i),
                    ),
            ),
          ),
        ),
        const SizedBox(height: AppTokens.spaceSmall),
        Text(
          l10n.videoClipsHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Lets the person pick pictures and films and puts them after what they have
/// already, or in place of the app's background.
Future<void> addOwnClips(
  BuildContext context,
  WidgetRef ref,
  VideoStart start,
) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final pick = ref.read(ownClipPickerProvider);
  final editor = ref.read(videoEditorProvider(start).notifier);
  final backgrounds = ref.read(videoBackgroundsProvider).value ?? const [];
  final now = ref.read(videoEditorProvider(start)).value?.scene;
  final room = OwnClip.most - (now is OwnScene ? now.clips.length : 0);
  try {
    final picked = await pick(room);
    if (picked.unread > 0) {
      messenger?.showSnackBar(AppSnackBar(l10n.videoClipUnread));
    }
    if (picked.clips.isEmpty || !context.mounted) return;
    editor.change((design) {
      final before = switch (design.scene) {
        OwnScene(:final clips) => clips,
        OfferedScene() || MushafScene() => const <OwnClip>[],
      };
      return overScene(
        design,
        OwnScene([...before, ...picked.clips].take(OwnClip.most).toList()),
        backgrounds,
      );
    });
  } on PlatformException catch (error, stack) {
    AppLogger.recovered(error, stack, 'ayah video picker');
    messenger?.showSnackBar(AppSnackBar(l10n.videoClipUnread));
  }
}

class _Clip extends ConsumerWidget {
  const _Clip({
    super.key,
    required this.clip,
    required this.number,
    required this.onTap,
  });

  final OwnClip clip;
  final int number;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final digits = ref.watch(displayDigitsFormatterProvider);
    return Semantics(
      button: true,
      label: context.clipName(clip, digits('$number')),
      excludeSemantics: true,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppTokens.radiusField),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  VideoClipStill(clip, decodeHeight: 240),
                  Material(
                    type: MaterialType.transparency,
                    child: InkWell(onTap: onTap),
                  ),
                ],
              ),
            ),
          ),
          Text(
            videoClock(ref, Duration(milliseconds: clip.ms)),
            textAlign: TextAlign.center,
            maxLines: 1,
            style: theme.textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _Add extends StatelessWidget {
  const _Add({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    key: const ValueKey('videoClipAdd'),
    tooltip: context.l10n.videoClipAdd,
    style: IconButton.styleFrom(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusField),
      ),
    ),
    onPressed: onTap,
    icon: const Icon(Icons.add_rounded),
  );
}

/// One clip: the part of a film that is shown or how long a picture stays,
/// its place among the others, and taking it out.
/// Opens the clip at [index] to be cut, moved or taken out.
Future<void> showClipSheet(BuildContext context, VideoStart start, int index) =>
    AppSheet.show<void>(
      context: context,
      builder: (_) => _ClipSheet(start: start, index: index),
    );

class _ClipSheet extends ConsumerStatefulWidget {
  const _ClipSheet({required this.start, required this.index});

  final VideoStart start;
  final int index;

  @override
  ConsumerState<_ClipSheet> createState() => _ClipSheetState();
}

class _ClipSheetState extends ConsumerState<_ClipSheet> {
  static String _speed(double speed) =>
      speed == speed.roundToDouble() ? '${speed.round()}' : '$speed';

  late int _index = widget.index;

  /// The ends while a slider is held, before they are the clip's.
  RangeValues? _held;

  List<OwnClip> get _clips =>
      switch (ref.read(videoEditorProvider(widget.start)).value?.scene) {
        OwnScene(:final clips) => clips,
        _ => const [],
      };

  void _set(List<OwnClip> clips) => ref
      .read(videoEditorProvider(widget.start).notifier)
      .change((design) => design.copyWith(scene: OwnScene(clips)));

  void _replace(OwnClip clip) => _set([..._clips]..[_index] = clip);

  void _move(int by) {
    final clips = [..._clips];
    clips.insert(_index + by, clips.removeAt(_index));
    setState(() => _index += by);
    _set(clips);
  }

  void _remove() {
    final clips = [..._clips]..removeAt(_index);
    Navigator.of(context).pop();
    final editor = ref.read(videoEditorProvider(widget.start).notifier);
    if (clips.isEmpty) {
      editor.useOffered();
    } else {
      editor.change((design) => design.copyWith(scene: OwnScene(clips)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final design = ref.watch(videoEditorProvider(widget.start)).value;
    final scene = design?.scene;
    if (scene is! OwnScene || _index >= scene.clips.length) {
      return const SizedBox.shrink();
    }
    final framing = design!.framing;
    final clips = scene.clips;
    final clip = clips[_index];
    String clock(num ms) => videoClock(ref, Duration(milliseconds: ms.round()));
    final ends =
        _held ?? RangeValues(clip.startMs.toDouble(), clip.endMs.toDouble());
    // A picture spread over a long recitation stays longer than the slider
    // otherwise goes.
    final most = math.max(OwnClip.pictureRange.$2, clip.ms);
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppTokens.gutterCompact,
        vertical: AppTokens.spaceMedium,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTokens.spaceSmall,
        children: [
          AppSheetTitle(
            context.clipName(
              clip,
              ref.watch(displayDigitsFormatterProvider)('${_index + 1}'),
            ),
            icon: clip.isImage ? Icons.image_outlined : Icons.movie_outlined,
          ),
          SizedBox(
            height: AppTokens.videoClipHeight,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppTokens.spaceSmall,
              children: [
                // As the video will show it; a film at both ends of what is
                // shown of it.
                for (final at in [clip.startMs, if (!clip.isImage) clip.endMs])
                  AspectRatio(
                    aspectRatio: framing.shape.aspectRatio,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        AppTokens.radiusField,
                      ),
                      child: VideoFramed(
                        framing: framing,
                        view: clip.view,
                        child: VideoClipStill(clip, atMs: at),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (clip.isImage) ...[
            Text(
              '${l10n.videoClipStays} ${clock(ends.end - ends.start)}',
              style: theme.textTheme.titleSmall,
            ),
            // The only picture stays for the whole recitation.
            if (clips.length == 1)
              Text(l10n.videoClipWhole, style: theme.textTheme.bodySmall)
            else
              Slider.adaptive(
                key: const ValueKey('videoClipStays'),
                value: ends.end.clamp(
                  OwnClip.pictureRange.$1.toDouble(),
                  most.toDouble(),
                ),
                min: OwnClip.pictureRange.$1.toDouble(),
                max: most.toDouble(),
                divisions: (most - OwnClip.pictureRange.$1) ~/ 1000,
                label: clock(ends.end),
                semanticFormatterCallback: clock,
                onChanged: (ms) => setState(() => _held = RangeValues(0, ms)),
                onChangeEnd: (ms) {
                  setState(() => _held = null);
                  _replace(clip.staying(ms.round()));
                },
              ),
          ] else ...[
            Text(
              '${l10n.videoClipCut} ${clock(ends.start)} – ${clock(ends.end)}',
              style: theme.textTheme.titleSmall,
            ),
            RangeSlider(
              key: const ValueKey('videoClipCut'),
              values: ends,
              max: clip.lengthMs.toDouble(),
              labels: RangeLabels(clock(ends.start), clock(ends.end)),
              semanticFormatterCallback: clock,
              onChanged: (to) {
                // Never cut to less than can be seen.
                if (to.end - to.start >= OwnClip.shortestMs) {
                  setState(() => _held = to);
                }
              },
              onChangeEnd: (_) {
                final to = _held;
                if (to == null) return;
                setState(() => _held = null);
                _replace(clip.cut(to.start.round(), to.end.round()));
              },
            ),
          ],
          if (!clip.isImage &&
              (ref.watch(videoSpeedsProvider).value ?? false)) ...[
            Text(
              '${l10n.videoClipSpeed} · ${clock(clip.ms)}',
              style: theme.textTheme.titleSmall,
            ),
            Wrap(
              spacing: AppTokens.spaceSmall,
              runSpacing: AppTokens.spaceSmall,
              children: [
                for (final speed in OwnClip.speeds)
                  ChoiceChip(
                    key: ValueKey('videoClipSpeed-$speed'),
                    // A number read the same way in both directions.
                    label: Text(
                      '×${ref.watch(displayDigitsFormatterProvider)(_speed(speed))}',
                      textDirection: TextDirection.ltr,
                    ),
                    selected: clip.speed == speed,
                    // Never so fast that there is nothing to see.
                    onSelected:
                        (clip.endMs - clip.startMs) / speed < OwnClip.shortestMs
                        ? null
                        : (_) => _replace(clip.sped(speed)),
                  ),
              ],
            ),
          ],
          Text(l10n.videoZoom, style: theme.textTheme.titleSmall),
          Slider.adaptive(
            key: const ValueKey('videoClipZoom'),
            value: clip.view.zoom,
            min: 1,
            max: VideoView.most,
            onChanged: (zoom) => _replace(
              clip.viewed(
                VideoView(zoom: zoom, x: clip.view.x, y: clip.view.y),
              ),
            ),
          ),
          Row(
            spacing: AppTokens.spaceSmall,
            children: [
              IconButton.outlined(
                key: const ValueKey('videoClipEarlier'),
                tooltip: l10n.videoClipEarlier,
                onPressed: _index > 0 ? () => _move(-1) : null,
                icon: const BackButtonIcon(),
              ),
              IconButton.outlined(
                key: const ValueKey('videoClipLater'),
                tooltip: l10n.videoClipLater,
                onPressed: _index < clips.length - 1 ? () => _move(1) : null,
                icon: const Icon(Icons.arrow_forward_rounded),
              ),
              Expanded(
                child: TextButton.icon(
                  key: const ValueKey('videoClipRemove'),
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                  onPressed: _remove,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l10n.videoClipRemove),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
