import 'dart:io';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_graphics/vector_graphics.dart';

/// The kinds of picture [AppImage] shows, told by the end of the name.
enum AppImageKind {
  /// A compiled vector (`.vec`).
  compiled,

  /// An SVG drawing.
  svg,

  /// PNG, JPEG, WebP, GIF, BMP, or anything else the platform decodes.
  raster;

  /// The kind of [source], a path or an address; a query is not part of the
  /// name.
  static AppImageKind of(String source) {
    final name = source.split(RegExp('[?#]')).first.toLowerCase();
    if (name.endsWith('.vec')) return compiled;
    if (name.endsWith('.svg')) return svg;
    return raster;
  }
}

/// Shows a picture of any kind from anywhere: an asset (`assets/…`), a web
/// address (`https://…`), or a file on the phone (an absolute path).
///
/// [fallback] stands in while it is read and stays if it cannot be, so a
/// missing or broken picture never shows an error. Without a [label] the
/// picture is decoration and a screen reader passes it by.
///
/// A compiled vector is an asset or an address, not a file.
class AppImage extends StatelessWidget {
  /// Creates the picture.
  const AppImage(
    this.source, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.fallback,
    this.label,
  });

  /// Where the picture is.
  final String source;

  /// The box's width.
  final double? width;

  /// The box's height.
  final double? height;

  /// How the picture fills the box.
  final BoxFit fit;

  /// Shown in its place while it is read, and for good if it fails.
  final Widget? fallback;

  /// What a screen reader says for it.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final picture = SizedBox(width: width, height: height, child: _picture());
    if (label == null) return ExcludeSemantics(child: picture);
    return Semantics(
      image: true,
      label: label,
      excludeSemantics: true,
      child: picture,
    );
  }

  Widget _picture() {
    final stand = fallback ?? const SizedBox.shrink();
    final web = source.startsWith('http://') || source.startsWith('https://');
    final file = source.startsWith('/');
    Widget waiting(BuildContext _) => stand;
    Widget failed(BuildContext _, Object _, StackTrace? _) => stand;
    // A raster picture has no placeholder of its own.
    Widget arriving(BuildContext _, Widget child, int? frame, bool atOnce) =>
        atOnce || frame != null ? child : stand;
    return switch (AppImageKind.of(source)) {
      AppImageKind.compiled when file => stand,
      AppImageKind.compiled => VectorGraphic(
        loader: web
            ? NetworkBytesLoader(Uri.parse(source))
            : AssetBytesLoader(source),
        width: width,
        height: height,
        fit: fit,
        placeholderBuilder: waiting,
        errorBuilder: failed,
      ),
      AppImageKind.svg => SvgPicture(
        web
            ? SvgNetworkLoader(source)
            : file
            ? SvgFileLoader(File(source))
            : SvgAssetLoader(source) as BytesLoader,
        width: width,
        height: height,
        fit: fit,
        placeholderBuilder: waiting,
        errorBuilder: failed,
      ),
      AppImageKind.raster => Image(
        image: web
            ? NetworkImage(source)
            : file
            ? FileImage(File(source))
            : AssetImage(source) as ImageProvider,
        width: width,
        height: height,
        fit: fit,
        frameBuilder: arriving,
        errorBuilder: failed,
      ),
    };
  }
}
