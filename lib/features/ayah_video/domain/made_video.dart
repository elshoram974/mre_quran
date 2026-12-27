import 'ayah_video.dart';

/// A video that was made and is kept on the phone.
typedef MadeVideo = ({
  /// Its name on the phone.
  String id,

  /// When it was made.
  DateTime madeAt,

  /// What it was made from, to open it again and change it.
  AyahVideoDesign design,

  /// Its film.
  String path,

  /// A still of it.
  String still,

  /// How long it is.
  Duration length,

  /// The room it takes, with its still.
  int bytes,

  /// Whether the person marked it, to find it first.
  bool favourite,
});
