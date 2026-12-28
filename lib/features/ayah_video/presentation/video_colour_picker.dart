import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';

/// Mixes a colour from its hue, how strong it is and how light.
class VideoColourPicker extends StatefulWidget {
  /// Creates the picker, now at [colour].
  const VideoColourPicker({
    super.key,
    required this.colour,
    required this.onChanged,
  });

  /// The colour it opens on, as an ARGB number.
  final int colour;

  /// Called with each colour mixed.
  final ValueChanged<int> onChanged;

  @override
  State<VideoColourPicker> createState() => _VideoColourPickerState();
}

class _VideoColourPickerState extends State<VideoColourPicker> {
  // Kept as mixed: a grey read back from its number has no hue left.
  late HSLColor _mixed = HSLColor.fromColor(Color(widget.colour));

  void _mix(HSLColor colour) {
    setState(() => _mixed = colour);
    widget.onChanged(colour.toColor().toARGB32());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget part(
      String key,
      String title,
      double value,
      double max,
      List<Color> along,
      ValueChanged<double> onChanged,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: AppTokens.spaceSmall),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTokens.radiusField),
            // Where the slider starts is where the reading does.
            gradient: LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: along,
            ),
          ),
          child: const SizedBox(height: AppTokens.spaceSmall),
        ),
        Slider.adaptive(
          key: ValueKey(key),
          value: value,
          max: max,
          semanticFormatterCallback: (at) => '${(at / max * 100).round()}%',
          onChanged: onChanged,
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        part('videoColourHue', l10n.videoColourHue, _mixed.hue, 360, [
          for (var hue = 0; hue <= 360; hue += 60)
            _mixed.withHue(hue.toDouble()).toColor(),
        ], (hue) => _mix(_mixed.withHue(hue))),
        part(
          'videoColourStrength',
          l10n.videoColourStrength,
          _mixed.saturation,
          1,
          [
            _mixed.withSaturation(0).toColor(),
            _mixed.withSaturation(1).toColor(),
          ],
          (strength) => _mix(_mixed.withSaturation(strength)),
        ),
        part('videoColourLight', l10n.videoColourLight, _mixed.lightness, 1, [
          for (final light in const [0.0, .5, 1.0])
            _mixed.withLightness(light).toColor(),
        ], (light) => _mix(_mixed.withLightness(light))),
      ],
    );
  }
}
