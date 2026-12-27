import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';

/// A slider for how big some text is shown, from smaller to larger, with the
/// size as a percentage beside its title. It changes nothing itself: the owner
/// keeps the size and draws its text at it.
class TextSizeSlider extends StatefulWidget {
  /// Creates the slider titled [title], now at [value] of the default size.
  const TextSizeSlider({
    super.key,
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    this.onChanged,
    this.onChangeEnd,
    this.formatDigits,
    this.hint,
    this.lessIcon = Icons.text_decrease,
    this.moreIcon = Icons.text_increase,
  });

  /// What the size is of: "Mushaf text", "Adhkar text".
  final String title;

  /// The size now, as a multiple of the default.
  final double value;

  /// The smallest size.
  final double min;

  /// The largest size.
  final double max;

  /// Called with each size the slider reaches, for text that follows the
  /// finger.
  final ValueChanged<double>? onChanged;

  /// Called with the size the slider is let go at, or that a screen reader
  /// stepped to: the one to keep. The slider shows the sizes in between
  /// itself.
  final ValueChanged<double>? onChangeEnd;

  /// Writes the percentage's digits as the person chose; Western digits when
  /// null.
  final String Function(String value)? formatDigits;

  /// A line under the slider, such as how else the size can be changed.
  final String? hint;

  /// What stands at the smallest end; the letters of a text size by default.
  final IconData lessIcon;

  /// What stands at the largest end.
  final IconData moreIcon;

  /// Steps between [min] and [max], 0.1 apart in the app's ranges.
  static const int _steps = 8;

  @override
  State<TextSizeSlider> createState() => _TextSizeSliderState();
}

class _TextSizeSliderState extends State<TextSizeSlider> {
  /// The size under the finger, until the owner's value catches up.
  double? _moving;

  /// Whether a finger (or a key) is on the slider: its last size comes with
  /// the end of the change. A screen reader's step on iOS has no end.
  bool _dragging = false;

  @override
  void didUpdateWidget(TextSizeSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dragging) _moving = null;
  }

  void _change(double value) {
    setState(() => _moving = value);
    widget.onChanged?.call(value);
    if (!_dragging) widget.onChangeEnd?.call(value);
  }

  void _end(double value) {
    _dragging = false;
    widget.onChangeEnd?.call(value);
  }

  String _percent(double value) {
    final percent = context.l10n.textSizePercent('${(value * 100).round()}');
    return widget.formatDigits?.call(percent) ?? percent;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = (_moving ?? widget.value).clamp(widget.min, widget.max);
    final percent = _percent(value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(widget.title, style: theme.textTheme.titleSmall),
            ),
            Text(
              percent,
              textDirection: TextDirection.ltr,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
        Row(
          children: [
            Icon(widget.lessIcon, size: 20),
            Expanded(
              child: Slider.adaptive(
                value: value,
                min: widget.min,
                max: widget.max,
                divisions: TextSizeSlider._steps,
                label: percent,
                // What the size would be, for a screen reader's preview of
                // the next or previous step.
                semanticFormatterCallback: _percent,
                onChangeStart: (_) => _dragging = true,
                onChanged: _change,
                onChangeEnd: _end,
              ),
            ),
            Icon(widget.moreIcon, size: 20),
          ],
        ),
        if (widget.hint case final hint?)
          Text(
            hint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}
