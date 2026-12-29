import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show BuildContext;
import 'package:vector_graphics/vector_graphics.dart' show BytesLoader;

import '../domain/svg_page.dart';

/// A page's layer as it was compiled.
class CompiledLayer extends BytesLoader {
  /// Creates the loader of [bytes].
  const CompiledLayer(this.bytes);

  /// The compiled picture.
  final Uint8List bytes;

  @override
  Future<ByteData> loadBytes(BuildContext? context) =>
      SynchronousFuture(ByteData.sublistView(bytes));

  // A layer is its own bytes: the same page gives the same picture.
  @override
  bool operator ==(Object other) =>
      other is CompiledLayer && identical(other.bytes, bytes);

  @override
  int get hashCode => identityHashCode(bytes);
}

/// [region] on a canvas whose top-left corner is the page point [origin], at
/// [scale] pixels per page unit, its lines spread [stretch] times.
Path regionPath(
  AyahRegion region, {
  required double scale,
  required PagePoint origin,
  double stretch = 1,
}) {
  final path = Path();
  for (final ring in region.rings) {
    path.addPolygon([
      for (final point in ring)
        Offset(
          (point.x - origin.x) * scale,
          (point.y - origin.y) * scale * stretch,
        ),
    ], true);
  }
  return path;
}
