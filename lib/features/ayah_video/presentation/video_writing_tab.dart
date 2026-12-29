import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_switch_tile.dart';
import '../../../core/widgets/text_size_slider.dart';
import '../../settings/application/digits_provider.dart';
import '../application/ayah_video_providers.dart';
import '../application/video_editor.dart';
import '../domain/ayah_video.dart';
import '../domain/video_shape.dart';
import '../domain/video_text.dart';
import 'video_colour_picker.dart';
import 'video_pictures.dart';

/// Writes on the video: the line under the ayahs, and words of the person's
/// own put anywhere, each with its font, weight, shadow, colour and size.
class VideoWritingTab extends ConsumerStatefulWidget {
  /// Creates the tab of [start]'s [design].
  const VideoWritingTab({
    super.key,
    required this.start,
    required this.design,
    required this.selected,
    required this.onSelected,
  });

  /// The editor.
  final VideoStart start;

  /// The video now.
  final AyahVideoDesign design;

  /// Which written text is being changed.
  final int selected;

  /// Changes it.
  final ValueChanged<int> onSelected;

  /// The colours offered before any other.
  static const List<Color> colours = [...AppPalette.videoInks, Colors.black];

  @override
  ConsumerState<VideoWritingTab> createState() => _VideoWritingTabState();
}

class _VideoWritingTabState extends ConsumerState<VideoWritingTab> {
  late final TextEditingController _under = TextEditingController(
    text: widget.design.ownText,
  )..addListener(() => _change((d) => d.copyWith(ownText: _under.text)));

  /// Whether any colour may be mixed.
  bool _mixing = false;

  void _change(AyahVideoDesign Function(AyahVideoDesign) change) =>
      ref.read(videoEditorProvider(widget.start).notifier).change(change);

  /// The selected text's place in the list; null when nothing is written.
  int? get _at => widget.design.texts.isEmpty
      ? null
      : widget.selected.clamp(0, widget.design.texts.length - 1);

  void _write(VideoText Function(VideoText) change) {
    final at = _at;
    if (at == null) return;
    _change((d) => d.copyWith(texts: [...d.texts]..[at] = change(d.texts[at])));
  }

  void _add() {
    final texts = widget.design.texts;
    widget.onSelected(texts.length);
    // Each a little lower than the last, so none hides another.
    _change(
      (d) => d.copyWith(
        texts: [
          ...d.texts,
          VideoText(y: .12 + .11 * d.texts.length),
        ],
      ),
    );
  }

  void _remove() {
    final at = _at;
    if (at == null) return;
    widget.onSelected(at == 0 ? 0 : at - 1);
    _change((d) => d.copyWith(texts: [...d.texts]..removeAt(at)));
  }

  @override
  void dispose() {
    _under.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final texts = widget.design.texts;
    final at = _at;
    final text = at == null ? null : texts[at];
    final small = Theme.of(context).textTheme.bodySmall;
    final mixed =
        text != null &&
        !VideoWritingTab.colours.any((c) => c.toARGB32() == text.colour);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppTokens.spaceSmall,
          runSpacing: AppTokens.spaceSmall,
          children: [
            for (final (i, one) in texts.indexed)
              ChoiceChip(
                key: ValueKey('videoText-$i'),
                label: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Text(
                    one.picture != null
                        ? l10n.videoPictureNumber(digits('${i + 1}'))
                        : one.text.trim().isEmpty
                        ? l10n.videoTextNumber(digits('${i + 1}'))
                        : one.text.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                selected: i == at,
                onSelected: (_) => widget.onSelected(i),
              ),
            if (texts.length < VideoText.most)
              ActionChip(
                key: const ValueKey('videoTextAdd'),
                avatar: const Icon(Icons.add_rounded),
                label: Text(l10n.videoAddText),
                onPressed: _add,
              ),
            if (texts.length < VideoText.most)
              ActionChip(
                key: const ValueKey('videoPictureAdd'),
                avatar: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(l10n.videoAddPicture),
                onPressed: () async {
                  final at = await addVideoPicture(context, ref, widget.start);
                  if (at != null && mounted) widget.onSelected(at);
                },
              ),
          ],
        ),
        if (text != null) ...[
          const SizedBox(height: AppTokens.spaceMedium),
          if (text.picture != null)
            Text(l10n.videoPictureHint, style: small)
          else ...[
            _Words(
              // Another field for another text.
              key: ValueKey('videoTextField-$at-${texts.length}'),
              text: text.text,
              onChanged: (words) => _write((t) => t.copyWith(text: words)),
            ),
            Text(l10n.videoWritingHint, style: small),
            const SizedBox(height: AppTokens.spaceMedium),
            AppSectionHeader(title: l10n.videoFontTitle),
            Wrap(
              spacing: AppTokens.spaceSmall,
              runSpacing: AppTokens.spaceSmall,
              children: [
                for (final font in VideoFont.values)
                  if (!font.added ||
                      (ref.watch(videoSpeedsProvider).value ?? false))
                    ChoiceChip(
                      key: ValueKey('videoFont-${font.name}'),
                      label: Text(
                        l10n.videoFont(font.name),
                        style: TextStyle(fontFamily: font.family),
                      ),
                      selected: text.font == font,
                      onSelected: (_) => _write((t) => t.copyWith(font: font)),
                    ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceSmall),
            AppSwitchTile(
              key: const ValueKey('videoBold'),
              value: text.bold,
              title: l10n.videoBold,
              onChanged: (bold) => _write((t) => t.copyWith(bold: bold)),
            ),
            const SizedBox(height: AppTokens.spaceSmall),
            AppSectionHeader(title: l10n.videoShadowTitle),
            Wrap(
              spacing: AppTokens.spaceSmall,
              runSpacing: AppTokens.spaceSmall,
              children: [
                for (final shadow in VideoTextShadow.values)
                  ChoiceChip(
                    key: ValueKey('videoShadow-${shadow.name}'),
                    label: Text(l10n.videoShadow(shadow.name)),
                    selected: text.shadow == shadow,
                    onSelected: (_) =>
                        _write((t) => t.copyWith(shadow: shadow)),
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMedium),
            AppSectionHeader(title: l10n.videoTextColour),
            Wrap(
              spacing: AppTokens.spaceSmall,
              runSpacing: AppTokens.spaceSmall,
              children: [
                for (final (i, colour) in VideoWritingTab.colours.indexed)
                  ChoiceChip(
                    key: ValueKey('videoTextColour-$i'),
                    label: _Swatch(colour),
                    tooltip: l10n.videoColourName(
                      i < AppPalette.videoInks.length
                          ? VideoInk.values[i].name
                          : 'black',
                    ),
                    selected: !_mixing && text.colour == colour.toARGB32(),
                    onSelected: (_) {
                      setState(() => _mixing = false);
                      _write((t) => t.copyWith(colour: colour.toARGB32()));
                    },
                  ),
                ChoiceChip(
                  key: const ValueKey('videoTextColourOther'),
                  label: Text(l10n.videoBorder(VideoBorder.custom.name)),
                  selected: _mixing || mixed,
                  onSelected: (_) => setState(() => _mixing = true),
                ),
              ],
            ),
            if (_mixing || mixed)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: AppTokens.spaceMedium,
                ),
                child: VideoColourPicker(
                  colour: text.colour,
                  onChanged: (colour) =>
                      _write((t) => t.copyWith(colour: colour)),
                ),
              ),
          ],
          const SizedBox(height: AppTokens.spaceMedium),
          TextSizeSlider(
            title: text.picture == null
                ? l10n.videoTextScale
                : l10n.videoPictureScale,
            value: text.size,
            min: text.sizeRange.$1,
            max: text.sizeRange.$2,
            lessIcon: text.picture == null
                ? Icons.text_decrease
                : Icons.photo_size_select_small_rounded,
            moreIcon: text.picture == null
                ? Icons.text_increase
                : Icons.photo_size_select_large_rounded,
            formatDigits: digits,
            onChanged: (size) => _write((t) => t.copyWith(size: size)),
            onChangeEnd: (size) => _write((t) => t.copyWith(size: size)),
          ),
          // Also turned by two fingers on the video.
          Text(
            text.picture == null ? l10n.videoTextTilt : l10n.videoPictureTilt,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          // Never mirrored: a tilt is seen the same in every language.
          Directionality(
            textDirection: TextDirection.ltr,
            child: Slider.adaptive(
              key: const ValueKey('videoTextAngle'),
              value: text.angle,
              min: -VideoText.tilt,
              max: VideoText.tilt,
              divisions: VideoText.tilt ~/ 1.5,
              label: digits('${text.angle.round()}°'),
              onChanged: (angle) => _write((t) => t.copyWith(angle: angle)),
            ),
          ),
          // Also by a slider, for one who cannot drag it on the video.
          Text(
            text.picture == null
                ? l10n.videoTextHeight
                : l10n.videoPictureHeight,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Slider.adaptive(
            key: const ValueKey('videoTextY'),
            value: text.y,
            onChanged: (y) => _write((t) => t.copyWith(y: y)),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('videoTextRemove'),
              onPressed: _remove,
              icon: const Icon(Icons.delete_outline_rounded),
              label: Text(
                text.picture == null
                    ? l10n.videoTextRemove
                    : l10n.videoPictureRemove,
              ),
            ),
          ),
        ],
        const SizedBox(height: AppTokens.spaceLarge),
        MRETextField(
          controller: _under,
          labelText: l10n.videoOwnText,
          hintText: l10n.videoOwnTextHint,
          maxLength: AyahVideoDesign.ownTextLimit,
          textInputAction: TextInputAction.done,
        ),
      ],
    );
  }
}

/// The field one written text is typed in.
class _Words extends StatefulWidget {
  const _Words({super.key, required this.text, required this.onChanged});

  final String text;
  final ValueChanged<String> onChanged;

  @override
  State<_Words> createState() => _WordsState();
}

class _WordsState extends State<_Words> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.text,
  )..addListener(() => widget.onChanged(_controller.text));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MRETextField(
    key: const ValueKey('videoTextWords'),
    controller: _controller,
    labelText: context.l10n.videoTextLabel,
    hintText: context.l10n.videoTextHint,
    maxLength: VideoText.limit,
    minLines: 1,
    maxLines: 4,
    keyboardType: TextInputType.multiline,
  );
}

/// A colour to choose, ringed so that white shows on a light chip.
class _Swatch extends StatelessWidget {
  const _Swatch(this.colour);

  final Color colour;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: AppTokens.spaceSmall + AppTokens.spaceHairline,
    backgroundColor: Theme.of(context).colorScheme.outline,
    child: CircleAvatar(radius: AppTokens.spaceSmall, backgroundColor: colour),
  );
}
