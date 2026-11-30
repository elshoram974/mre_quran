import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../quran_index/domain/quran_metadata.dart';
import 'reader_page_labels.dart';

/// The room around a Mushaf page, shared by the typeset and the printed
/// reader: a narrow side margin, and fixed room above and below where the
/// page's own header (surah, hizb, juz) and footer (page number) sit, so
/// they never cover the text. They belong to the page, so they turn with
/// it.
class MushafPageFrame extends StatelessWidget {
  /// Creates the frame around [child].
  const MushafPageFrame({
    super.key,
    required this.metadata,
    required this.page,
    required this.onTap,
    required this.child,
    this.spread = false,
    this.gutter = AppTokens.readerGutter,
    this.sheetWidth,
  });

  /// Quran structure, for the labels.
  final QuranMetadata metadata;

  /// Page number, 1–604.
  final int page;

  /// Called when the page is tapped.
  final VoidCallback onTap;

  /// The page body.
  final Widget child;

  /// Margin at each side of the page body.
  final double gutter;

  /// How wide the page is drawn in a body box of the given size, when it
  /// may be narrower than the box (a printed page fitted to the height).
  /// The header and footer span the same width, as a printed page's do.
  /// Null when the page fills its box.
  final double Function(Size body)? sheetWidth;

  /// Whether this page faces another. Its onward arrow then only shows on the
  /// outer edge.
  final bool spread;

  /// The size of the page body in a frame of [frame].
  static Size bodyIn(Size frame, {required double gutter}) => Size(
    math.max(0, frame.width - 2 * gutter),
    math.max(
      0,
      frame.height -
          AppTokens.readerHeaderExtent -
          AppTokens.readerFooterExtent,
    ),
  );

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Stack(
      children: [
        Positioned.fill(
          child: Padding(
            padding: EdgeInsetsDirectional.only(
              top: AppTokens.readerHeaderExtent,
              bottom: AppTokens.readerFooterExtent,
              start: gutter,
              end: gutter,
            ),
            child: child,
          ),
        ),
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final body = bodyIn(constraints.biggest, gutter: gutter);
              final width = math.min(
                body.width,
                sheetWidth?.call(body) ?? body.width,
              );
              // Centred over the page, so the same both ways.
              return Padding(
                padding: EdgeInsetsDirectional.symmetric(
                  horizontal: (constraints.maxWidth - width) / 2,
                ),
                child: ReaderPageLabels(
                  metadata: metadata,
                  page: page,
                  spread: spread,
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}
