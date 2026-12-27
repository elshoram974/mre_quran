import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../application/recitation_controller.dart';
import 'player_words.dart';

/// The progress of the surah being heard (or of a playlist entry's part of
/// it), to drag, with its times. What comes after it in the queue is not on the
/// bar (D-267).
///
/// One position is shown by the thumb and by the elapsed time: the one under
/// the finger while dragging (with a floating label naming the ayah it is on),
/// then the target until the player has moved there, else the player's own.
/// The bar fills in the reading direction, the elapsed time sits at its start
/// and the whole length at its end (with «≈» before it while some lengths are
/// estimates). A step by keyboard or by a screen reader moves the player at
/// once.
class QueueSeekBar extends ConsumerStatefulWidget {
  /// Creates the bar; [onHero] suits it to a hero card's tinted surface.
  const QueueSeekBar({super.key, this.onHero = false});

  /// Whether the bar lies on a hero card (the Listen page's now-playing
  /// card), so its inks follow the card's own and not the page's.
  final bool onHero;

  /// The index of the item at [index] of [length] items, kept inside them; null
  /// when there are none. A timeline may briefly be out of step with the queue.
  @visibleForTesting
  static int? safeItemIndex(int index, int length) =>
      length == 0 ? null : index.clamp(0, length - 1);

  @override
  ConsumerState<QueueSeekBar> createState() => _QueueSeekBarState();
}

class _QueueSeekBarState extends ConsumerState<QueueSeekBar> {
  /// How long a target is kept on show while the player gets there.
  static const Duration _settleTimeout = Duration(seconds: 2);

  /// How near the player's place must be to the target to count as there.
  static const Duration _tolerance = Duration(seconds: 1);

  /// The place the person asked for, as a share of the whole (0 to 1), until
  /// the player is there; else null. A share, not a time, so the thumb stays
  /// put when an estimated total changes under the finger.
  double? _pending;

  /// Whether a finger is on the thumb.
  bool _dragging = false;

  /// Whether the target was sent to the player and is being waited for.
  bool _settling = false;
  Timer? _timeout;

  @override
  void dispose() {
    _timeout?.cancel();
    super.dispose();
  }

  Duration? get _total =>
      ref.read(recitationControllerProvider).sectionDuration;

  bool _reached(double fraction, Duration position) {
    final total = _total;
    if (total == null) return true;
    final target = total.inMilliseconds * fraction;
    return (position.inMilliseconds - target).abs() <=
        _tolerance.inMilliseconds;
  }

  void _clear() {
    _timeout?.cancel();
    _settling = false;
    if (mounted) setState(() => _pending = null);
  }

  Future<void> _commit(double fraction) async {
    final total = _total;
    if (total == null) return;
    setState(() => _pending = fraction);
    _settling = true;
    _timeout?.cancel();
    await ref
        .read(recitationControllerProvider.notifier)
        .seekInSection(
          Duration(milliseconds: (total.inMilliseconds * fraction).round()),
        );
    if (!mounted || _pending != fraction) return;
    if (_reached(
      fraction,
      ref.read(recitationControllerProvider).sectionPosition,
    )) {
      _clear();
    } else {
      // Keep the target until the player has got there, or for a short while.
      _timeout = Timer(_settleTimeout, () {
        if (_pending == fraction) _clear();
      });
    }
  }

  /// The time at [target] and, when known, the ayah it falls on.
  String _dragLabel(PlayerWords words, Duration target) {
    final place = _placeAt(words, target);
    final time = words.time(target);
    return place.isEmpty ? time : '$time · $place';
  }

  /// The ayah the thumb is on at [target]. Empty when the queue and the timeline are out of step.
  String _placeAt(PlayerWords words, Duration target) {
    final state = ref.read(recitationControllerProvider);
    final queue = state.queue;
    if (queue.isEmpty || state.timeline.isEmpty) return '';
    final index = QueueSeekBar.safeItemIndex(
      state.timeline.itemAt(state.sectionStart + target),
      queue.length,
    );
    if (index == null) return '';
    return words.part(queue.items[index]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final (position, duration, estimated) = ref.watch(
      recitationControllerProvider.select(
        (s) => (s.sectionPosition, s.sectionDuration, s.queueEstimated),
      ),
    );
    ref.listen(recitationControllerProvider.select((s) => s.sectionPosition), (
      _,
      position,
    ) {
      final pending = _pending;
      if (_settling && !_dragging && pending != null) {
        if (_reached(pending, position)) _clear();
      }
    });
    // Another surah is another bar: a place asked for on the last one is not
    // one on this.
    ref.listen(
      recitationControllerProvider.select((s) => (s.item?.surah, s.entryId)),
      (_, _) {
        if (_pending != null) _clear();
      },
    );
    final words = PlayerWords.watch(context, ref);
    final total = (duration?.inMilliseconds ?? 0).toDouble();
    final seekable = total > 0;
    final shown = seekable
        ? (_pending == null
                  ? position.inMilliseconds.toDouble()
                  : _pending! * total)
              .clamp(0.0, total)
        : 0.0;
    final shownTime = Duration(milliseconds: shown.round());
    final scheme = theme.colorScheme;
    final ink = widget.onHero
        ? scheme.onPrimaryContainer
        : scheme.onSurfaceVariant;
    final labelStyle = theme.textTheme.labelMedium?.copyWith(color: ink);
    final totalText = duration == null
        ? words.time(null)
        : estimated
        ? l10n.playerTotalEstimated(words.time(duration))
        : words.time(duration);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          container: true,
          label: l10n.playerSeek,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppTokens.minTarget),
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                showValueIndicator: ShowValueIndicator.onDrag,
                // Unknown length: plainly off, never a bar that looks stuck.
                disabledActiveTrackColor: ink.withValues(alpha: 0.38),
                disabledInactiveTrackColor: ink.withValues(alpha: 0.12),
                disabledThumbColor: ink.withValues(alpha: 0.38),
                // On the hero card every part is drawn in the card's own ink,
                // which holds its contrast on the card's tint.
                activeTrackColor: widget.onHero ? ink : null,
                thumbColor: widget.onHero ? ink : null,
                overlayColor: widget.onHero
                    ? ink.withValues(alpha: 0.12)
                    : null,
                valueIndicatorColor: widget.onHero ? ink : null,
                valueIndicatorTextStyle: widget.onHero
                    ? theme.textTheme.labelMedium?.copyWith(
                        color: scheme.primaryContainer,
                      )
                    : null,
                inactiveTrackColor: widget.onHero
                    ? scheme.onPrimaryContainer.withValues(
                        alpha: AppTokens.heroTrackOpacity,
                      )
                    : null,
              ),
              child: Slider(
                value: shown,
                max: seekable ? total : 1,
                label: _dragging && seekable
                    ? _dragLabel(words, shownTime)
                    : null,
                semanticFormatterCallback: (_) => l10n.playerSeekValue(
                  words.time(shownTime),
                  words.time(duration),
                ),
                onChangeStart: seekable
                    ? (_) => setState(() => _dragging = true)
                    : null,
                onChanged: seekable
                    ? (value) {
                        if (_dragging) {
                          setState(() => _pending = value / total);
                        } else {
                          // A step by keyboard or by a screen reader.
                          _commit(value / total);
                        }
                      }
                    : null,
                onChangeEnd: seekable
                    ? (value) {
                        setState(() => _dragging = false);
                        _commit(value / total);
                      }
                    : null,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppTokens.spaceMedium,
          ),
          child: ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              // Long totals wrap at large text instead of overflowing.
              children: [
                Flexible(
                  child: Text(
                    words.time(seekable ? shownTime : null, widest: duration),
                    style: labelStyle,
                  ),
                ),
                Flexible(
                  child: Text(
                    totalText,
                    textAlign: TextAlign.end,
                    style: labelStyle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
