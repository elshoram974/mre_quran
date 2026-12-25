import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../fallback_assets/fallback_art.dart';

/// The files the installed app carries. A patch brings new code but no new
/// assets, so a picture added since the release is not among them.
final bundledAssetsProvider = FutureProvider<Set<String>>(
  (ref) async =>
      (await AssetManifest.loadFromAssetBundle(rootBundle))
          .listAssets()
          .toSet(),
);

/// A picture on a disc: the shipped [asset] where the app has it, else [draw]n.
/// Decoration: the words beside it say what it is.
class AppArt extends ConsumerWidget {
  /// Creates the picture, [size] across.
  const AppArt({
    super.key,
    required this.asset,
    required this.draw,
    required this.disc,
    required this.size,
  });

  /// The SVG to show.
  final String asset;

  /// The same picture, drawn.
  final ArtDrawing draw;

  /// The colour of the disc behind it.
  final Color disc;

  /// Width and height of the disc.
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inner = size * 0.8;
    final drawn = CustomPaint(
      size: Size.square(inner),
      painter: FallbackArtPainter(draw),
    );
    final picture = ref
        .watch(bundledAssetsProvider)
        .when(
          data: (files) => files.contains(asset)
              ? SvgPicture.asset(
                  asset,
                  width: inner,
                  height: inner,
                  errorBuilder: (_, _, _) => drawn,
                )
              : drawn,
          error: (_, _) => drawn,
          loading: () => const SizedBox.shrink(),
        );
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: disc, shape: BoxShape.circle),
        child: picture,
      ),
    );
  }
}
