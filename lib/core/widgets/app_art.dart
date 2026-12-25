import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_graphics/vector_graphics.dart';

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

  /// The compiled picture (`.vec`) to show.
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
    // The drawing stands in until the picture is read, so the disc is never
    // empty, and for good where the app does not carry it.
    final bundled =
        ref.watch(bundledAssetsProvider).value?.contains(asset) ?? false;
    final picture = bundled
        ? VectorGraphic(
            loader: AssetBytesLoader(asset),
            width: inner,
            height: inner,
            placeholderBuilder: (_) => drawn,
            errorBuilder: (_, _, _) => drawn,
          )
        : drawn;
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
