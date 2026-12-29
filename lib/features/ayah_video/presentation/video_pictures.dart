import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../application/video_editor.dart';
import '../data/own_scene_picker.dart';
import '../domain/video_text.dart';

/// The longest side a picture over the video is read at: the video is no
/// wider than this.
const int _side = 1080;

/// A picture of the person's own, read to be drawn over a video; null when the
/// file is gone or is not a picture.
final videoPictureProvider = FutureProvider.autoDispose
    .family<ui.Image?, String>((ref, path) async {
      try {
        final codec = await ui.instantiateImageCodecWithSize(
          await ui.ImmutableBuffer.fromFilePath(path),
          getTargetSize: (width, height) => math.max(width, height) <= _side
              ? const ui.TargetImageSize()
              : width > height
              ? const ui.TargetImageSize(width: _side)
              : const ui.TargetImageSize(height: _side),
        );
        final frame = await codec.getNextFrame();
        codec.dispose();
        if (!ref.mounted) {
          frame.image.dispose();
          return null;
        }
        ref.onDispose(frame.image.dispose);
        return frame.image;
      } on Object catch (error, stack) {
        AppLogger.recovered(error, stack, 'A picture could not be read');
        return null;
      }
    });

/// Lets the person pick a picture and puts it over the video of [start];
/// gives its place among what is written, or null when none was put.
Future<int?> addVideoPicture(
  BuildContext context,
  WidgetRef ref,
  VideoStart start,
) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final pick = ref.read(videoPicturePickerProvider);
  final editor = ref.read(videoEditorProvider(start).notifier);
  try {
    final path = await pick();
    // Left while picking: there is nothing to put it on.
    if (path == null || !context.mounted) return null;
    final now = ref.read(videoEditorProvider(start)).value;
    if (now == null || now.texts.length >= VideoText.most) return null;
    editor.change(
      (design) => design.copyWith(
        texts: [
          ...design.texts,
          VideoText(picture: path, y: .2),
        ],
      ),
    );
    return now.texts.length;
  } on PlatformException catch (error, stack) {
    AppLogger.recovered(error, stack, 'ayah video picture');
    messenger?.showSnackBar(AppSnackBar(l10n.videoClipUnread));
    return null;
  }
}
