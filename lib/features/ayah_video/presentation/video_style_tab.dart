import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';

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
  late final TextEditingController _own = TextEditingController(
    text: widget.design.ownText,
  )..addListener(_written);

  void _change(AyahVideoDesign Function(AyahVideoDesign) change) =>
      ref.read(videoEditorProvider(widget.start).notifier).change(change);

  void _written() => _change((d) => d.copyWith(ownText: _own.text));

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final design = widget.design;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final (smallest, largest) = AyahVideoDesign.textScales;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MRETextField(
          controller: _own,
          labelText: l10n.videoOwnText,
          hintText: l10n.videoOwnTextHint,
          maxLength: AyahVideoDesign.ownTextLimit,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: AppTokens.spaceSmall),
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
                    : CircleAvatar(
                        backgroundColor: scheme.outline,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.all(1),
                          child: CircleAvatar(
                            backgroundColor: AppPalette.videoInks[ink.index],
                          ),
                        ),
                      ),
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
        TextSizeSlider(
          title: l10n.videoShade,
          value: design.shade,
          min: 0,
          max: 2,
          formatDigits: digits,
          onChangeEnd: (shade) => _change((d) => d.copyWith(shade: shade)),
        ),
      ],
    );
  }
}
