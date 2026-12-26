import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../fallback_assets/fallback_art.dart';
import 'app_image.dart';

/// The files the installed app carries. A patch brings new code but no new
/// assets, so a picture added since the release is not among them.
final bundledAssetsProvider = FutureProvider<Set<String>>(
  (ref) async =>
      (await AssetManifest.loadFromAssetBundle(rootBundle))
          .listAssets()
          .toSet(),
);

/// The formats a picture put in an assets folder by hand may have. One found
/// beside the compiled picture, under the same name, is shown instead of it.
const List<String> _ownFormats = ['svg', 'png', 'webp', 'jpg', 'jpeg', 'gif'];

/// Which file of [bundled] shows the picture built as [asset]: the one put
/// there by hand, else [asset] itself, else null when the app carries neither.
String? pictureFile(String asset, Set<String> bundled) {
  final stem = asset.substring(0, asset.lastIndexOf('.'));
  for (final format in _ownFormats) {
    if (bundled.contains('$stem.$format')) return '$stem.$format';
  }
  return bundled.contains(asset) ? asset : null;
}

/// A picture on a disc: the shipped [asset] where the app has it, else [draw]n.
/// A picture of the same name in another format takes its place
/// ([pictureFile]).
/// Decoration: the words beside it say what it is.
class AppArt extends ConsumerWidget {
  /// Creates the picture, [size] across.
  const AppArt({
    super.key,
    required this.asset,
    required this.draw,
    required this.size,
  });

  /// The compiled picture (`.vec`) to show.
  final String asset;

  /// The same picture, drawn.
  final ArtDrawing draw;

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
    final file = pictureFile(
      asset,
      ref.watch(bundledAssetsProvider).value ?? const {},
    );
    final picture = file == null
        ? drawn
        : AppImage(file, width: inner, height: inner, fallback: drawn);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        // The accent the person chose, pale on a light paper and deep on a
        // dark one. The picture is the same on both.
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          shape: BoxShape.circle,
        ),
        child: picture,
      ),
    );
  }
}
