import 'package:meta/meta.dart';

/// The sections of the backgrounds, in the order they are shown.
enum VideoSection {
  /// The greatness of creation: cloud shadows over mountains, seas of cloud.
  /// First, so it is what the person sees first.
  majesty,

  /// Waves and shores.
  sea,

  /// Clouds, storms and light.
  sky,

  /// Stars, the moon, lightning.
  night,

  /// Mountains and valleys.
  mountains,

  /// Falls, rivers and lakes.
  water,

  /// Trees and leaves.
  forest,

  /// Flowers.
  flowers,

  /// Open land.
  fields,

  /// Snow and ice.
  snow,
}

/// A moving background the app offers: a short film that goes round without
/// an end.
@immutable
class VideoBackground {
  /// Creates a background.
  const VideoBackground({
    required this.id,
    required this.section,
    required this.path,
    required this.bytes,
    required this.sha256,
    required this.shipped,
  });

  /// Reads one of the list the app ships; null for a section this version
  /// does not know.
  static VideoBackground? fromJson(Map<String, Object?> json) {
    final section = VideoSection.values.asNameMap()[json['section']];
    if (section == null) return null;
    final listed = json['id']! as String;
    // The list carried two names twice, for two films each (D-298). The lists
    // inside installed apps still do, and a patch cannot change them.
    final reused = section == VideoSection.majesty && _reused.contains(listed);
    return VideoBackground(
      id: reused ? '$_majesty$listed' : listed,
      section: section,
      path: json['path']! as String,
      bytes: json['bytes']! as int,
      sha256: json['sha256']! as String,
      // The loop the app carries under this name is the other film.
      shipped: !reused && json['shipped']! as bool,
    );
  }

  static const Set<String> _reused = {'cloud_sea', 'cloud_peaks'};
  static const String _majesty = 'majesty_';

  /// Where the still of the background [id] is under the media address, for
  /// the two an older install may not carry; null for every other.
  static String? posterPath(String id) {
    if (!id.startsWith(_majesty)) return null;
    final name = id.substring(_majesty.length);
    return _reused.contains(name) ? 'backgrounds/majesty/$name.jpg' : null;
  }

  /// Its name in files and saved videos.
  final String id;

  /// Where it is shown.
  final VideoSection section;

  /// Its place under the app's media address.
  final String path;

  /// The size of its film.
  final int bytes;

  /// The SHA-256 of its film.
  final String sha256;

  /// Whether the app carries it, so it needs no network.
  final bool shipped;
}
