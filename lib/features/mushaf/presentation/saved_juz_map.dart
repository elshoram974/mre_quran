import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/press_scale.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../domain/saved_pages.dart';

/// Each juz of the Mushaf as a tile whose marks, one per page, fill in where
/// the page is on the phone; a whole juz is tinted, the reader's juz
/// ([page]'s) outlined. A tap goes to the juz's first saved page ([onGo]);
/// a juz with none is dimmed and not a button.
///
/// The tiles take as many to a row as fit a share of the 30 juz, so rows
/// come out even, and fewer as the text grows.
class SavedJuzMap extends StatelessWidget {
  /// Creates the map of [saved] over [metadata]'s juz.
  const SavedJuzMap({
    super.key,
    required this.metadata,
    required this.saved,
    required this.page,
    required this.onGo,
  });

  /// Where each juz begins.
  final QuranMetadata metadata;

  /// The pages on the phone.
  final SavedPages saved;

  /// The page the reader is on.
  final int page;

  /// Goes to the page chosen.
  final ValueChanged<int> onGo;

  /// How many tiles a row may hold: a whole share of the 30 juz, so the
  /// rows come out even.
  static const List<int> _columns = [15, 10, 6, 5, 3];

  /// The least width of a tile at the normal text size.
  static const double _tileWidth = AppTokens.minTarget;

  @override
  Widget build(BuildContext context) {
    final juzs = metadata.juzs;
    final current = metadata.juzOfPage(page).number;
    final least = MediaQuery.textScalerOf(context).scale(_tileWidth);
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppTokens.spaceSmall;
        final columns = _columns.firstWhere(
          (count) =>
              (constraints.maxWidth - gap * (count - 1)) / count >= least,
          orElse: () => _columns.last,
        );
        final rows = (juzs.length / columns).ceil();
        return Column(
          children: [
            for (var row = 0; row < rows; row++) ...[
              if (row > 0) const SizedBox(height: gap),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var column = 0; column < columns; column++) ...[
                      if (column > 0) const SizedBox(width: gap),
                      Expanded(
                        child: row * columns + column < juzs.length
                            ? _juzTile(juzs, row * columns + column, current)
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _juzTile(List<Juz> juzs, int index, int current) {
    final juz = juzs[index];
    final last = index + 1 < juzs.length
        ? juzs[index + 1].startPage - 1
        : metadata.pageCount;
    final first = juz.startPage;
    final target = saved.firstIn(first, last);
    return _JuzTile(
      number: juz.number,
      first: first,
      last: last,
      saved: saved,
      current: juz.number == current,
      onTap: target == null ? null : () => onGo(target),
    );
  }
}

class _JuzTile extends ConsumerWidget {
  const _JuzTile({
    required this.number,
    required this.first,
    required this.last,
    required this.saved,
    required this.current,
    required this.onTap,
  });

  final int number;
  final int first;
  final int last;
  final SavedPages saved;
  final bool current;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final digits = ref.watch(digitsFormatterProvider);
    final count = saved.countIn(first, last);
    final total = last - first + 1;
    final full = count == total;
    final background = full
        ? scheme.primaryContainer
        : scheme.surfaceContainerHigh;
    final foreground = full
        ? scheme.onPrimaryContainer
        : count == 0
        ? scheme.onSurfaceVariant
        : scheme.onSurface;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTokens.radiusBadge),
      side: current
          ? BorderSide(color: scheme.primary, width: AppTokens.selectedOutline)
          : BorderSide.none,
    );
    final tile = Material(
      color: background,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppTokens.minTarget),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppTokens.spaceSmall,
              vertical: AppTokens.spaceSmall,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  digits(number),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: foreground,
                    fontWeight: count > 0 ? FontWeight.w700 : null,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceTiny),
                _PageStrip(
                  saved: [
                    for (var p = first; p <= last; p++) saved.contains(p),
                  ],
                  filled: scheme.primary,
                  empty: scheme.outlineVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Semantics(
      button: onTap != null,
      enabled: onTap != null,
      label: l10n.savedJuzLabel(digits(number), digits(count), digits(total)),
      excludeSemantics: true,
      child: onTap == null
          ? Opacity(opacity: AppTokens.inertOpacity, child: tile)
          : PressScale(child: tile),
    );
  }
}

/// A juz's pages as small marks in two rows, a saved one filled. They run
/// right to left in every language, as the Mushaf's pages do.
class _PageStrip extends StatelessWidget {
  const _PageStrip({
    required this.saved,
    required this.filled,
    required this.empty,
  });

  final List<bool> saved;
  final Color filled;
  final Color empty;

  static const double _mark = 4;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _mark * 2 + AppTokens.spaceHairline,
    width: double.infinity,
    child: CustomPaint(
      painter: _PageStripPainter(saved: saved, filled: filled, empty: empty),
    ),
  );
}

class _PageStripPainter extends CustomPainter {
  _PageStripPainter({
    required this.saved,
    required this.filled,
    required this.empty,
  });

  final List<bool> saved;
  final Color filled;
  final Color empty;

  @override
  void paint(Canvas canvas, Size size) {
    if (saved.isEmpty) return;
    const gap = 1.0;
    const rows = 2;
    final columns = (saved.length / rows).ceil();
    final width = math.max(1.0, (size.width - gap * (columns - 1)) / columns);
    final height = (size.height - AppTokens.spaceHairline) / rows;
    final on = Paint()..color = filled;
    final off = Paint()..color = empty;
    for (var i = 0; i < saved.length; i++) {
      final row = i ~/ columns;
      final column = i % columns;
      // mushaf-physical-geometry: the first page sits at the right end, as
      // in the Mushaf, whatever the language.
      final right = size.width - column * (width + gap);
      final top = row * (height + AppTokens.spaceHairline);
      canvas.drawRRect(
        RRect.fromLTRBR(
          right - width,
          top,
          right,
          top + height,
          const Radius.circular(1),
        ),
        saved[i] ? on : off,
      );
    }
  }

  @override
  bool shouldRepaint(_PageStripPainter old) =>
      old.filled != filled || old.empty != empty || !_same(old.saved, saved);

  static bool _same(List<bool> a, List<bool> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
