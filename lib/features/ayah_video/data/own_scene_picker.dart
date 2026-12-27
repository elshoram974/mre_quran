import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../domain/ayah_video.dart';

/// Lets the person pick a picture or a film in the system's own picker, which
/// needs no permission; null when they pick none. Tests override it.
final ownScenePickerProvider = Provider<Future<OwnScene?> Function()>(
  (ref) => () async {
    final picked = await ImagePicker().pickMedia();
    if (picked == null) return null;
    final type = picked.mimeType;
    final isFilm = type != null
        ? type.startsWith('video/')
        : _films.hasMatch(picked.path.toLowerCase());
    return OwnScene(picked.path, isImage: !isFilm);
  },
);

final RegExp _films = RegExp(r'\.(mp4|mov|m4v|webm|mkv|3gp|avi)$');
