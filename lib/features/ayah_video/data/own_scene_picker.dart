import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../application/ayah_video_providers.dart';
import '../domain/own_clip.dart';

/// What was picked, and how many films of it the phone cannot play.
typedef PickedClips = ({List<OwnClip> clips, int unread});

/// Lets the person pick pictures and films, up to the number given, in the
/// system's own picker, which needs no permission. Tests override it.
final ownClipPickerProvider = Provider<Future<PickedClips> Function(int most)>((
  ref,
) {
  final exporter = ref.watch(videoExporterProvider);
  return (most) async {
    final picker = ImagePicker();
    // The system's picker takes no limit under two.
    final picked = most > 1
        ? await picker.pickMultipleMedia(
            limit: most,
            maxWidth: _side,
            maxHeight: _side,
          )
        : [?await picker.pickMedia(maxWidth: _side, maxHeight: _side)];
    final clips = <OwnClip>[];
    var unread = 0;
    // An older picker lets more be chosen than it was asked for.
    for (final file in picked.take(most)) {
      final type = file.mimeType;
      final isFilm = type != null
          ? type.startsWith('video/')
          : _films.hasMatch(file.path.toLowerCase());
      if (!isFilm) {
        clips.add(OwnClip.picture(file.path));
        continue;
      }
      final length = await exporter.filmLength(file.path) ?? 0;
      if (length < OwnClip.shortestMs) {
        unread++;
      } else {
        clips.add(OwnClip.film(file.path, lengthMs: length));
      }
    }
    return (clips: clips, unread: unread);
  };
});

/// Lets the person pick one picture to put over the video; null when they
/// pick none. Tests override it.
final videoPicturePickerProvider = Provider<Future<String?> Function()>(
  (ref) => () async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: _side,
      maxHeight: _side,
    );
    return file?.path;
  },
);

/// The longest side a picture is brought down to: enough to fill the video,
/// and small enough for the phone to draw.
const double _side = 2560;

final RegExp _films = RegExp(r'\.(mp4|mov|m4v|webm|mkv|3gp|avi)$');
