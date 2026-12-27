import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../domain/ayah_video.dart';
import '../domain/made_video.dart';

/// Keeps the videos the person made, each in a folder of its own with a still
/// and the design it was made from, until the person deletes it.
class MadeVideosStore {
  /// Creates a store under [directory].
  MadeVideosStore({Future<Directory> Function()? directory})
    : _directory = directory ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _directory;

  static const String _film = 'video.mp4';
  static const String _still = 'still.png';
  static const String _design = 'design.json';

  Future<Directory> _folder() async =>
      Directory('${(await _directory()).path}/ayah_videos');

  /// Where the exporter may write a film before it is [keep]t. What a video
  /// that was never finished left there is thrown away.
  Future<String> draftPath() async {
    final draft = Directory('${(await _folder()).path}/.draft');
    if (await draft.exists()) await draft.delete(recursive: true);
    await draft.create(recursive: true);
    return '${draft.path}/$_film';
  }

  /// Keeps the finished film at [draft], made [at] from [design], with its
  /// [still]. A picture or film of the person's own is kept with it, so the
  /// video can still be changed when theirs is gone.
  Future<MadeVideo> keep(
    String draft, {
    required AyahVideoDesign design,
    required Uint8List still,
    required Duration length,
    required DateTime at,
  }) async {
    final folder = File(draft).parent;
    await File('${folder.path}/$_still').writeAsBytes(still);
    var kept = design;
    if (design.scene case final OwnScene own) {
      final dot = own.path.lastIndexOf('.');
      final name = 'own${dot < 0 ? '' : own.path.substring(dot)}';
      await File(own.path).copy('${folder.path}/$name');
      kept = design.copyWith(scene: OwnScene(name, isImage: own.isImage));
    }
    // Last: a folder without it is not a video.
    await File('${folder.path}/$_design').writeAsString(
      jsonEncode({
        'madeAt': at.toUtc().toIso8601String(),
        'ms': length.inMilliseconds,
        'design': kept.toJson(),
      }),
      flush: true,
    );
    final id = '${at.toUtc().microsecondsSinceEpoch}';
    final home = await folder.rename('${folder.parent.path}/$id');
    return (await _read(home))!;
  }

  /// The videos on the phone, the newest first.
  Future<List<MadeVideo>> all() async {
    final folder = await _folder();
    if (!await folder.exists()) return const [];
    final videos = <MadeVideo>[
      await for (final entry in folder.list())
        if (entry is Directory) ?await _read(entry),
    ];
    return videos..sort((a, b) => b.madeAt.compareTo(a.madeAt));
  }

  Future<MadeVideo?> _read(Directory folder) async {
    final id = folder.path.split(Platform.pathSeparator).last;
    if (id.startsWith('.')) return null;
    try {
      final json = jsonDecode(
        await File('${folder.path}/$_design').readAsString(),
      );
      if (json case {
        'madeAt': final String madeAt,
        'ms': final int ms,
        'design': final Object design,
      }) {
        var read = AyahVideoDesign.fromJson(design);
        if (read == null) return null;
        if (read.scene case final OwnScene own) {
          read = read.copyWith(
            scene: OwnScene('${folder.path}/${own.path}', isImage: own.isImage),
          );
        }
        var bytes = 0;
        await for (final file in folder.list()) {
          if (file is File) bytes += await file.length();
        }
        return (
          id: id,
          madeAt: DateTime.parse(madeAt).toLocal(),
          design: read,
          path: '${folder.path}/$_film',
          still: '${folder.path}/$_still',
          length: Duration(milliseconds: ms),
          bytes: bytes,
        );
      }
    } on Object catch (error) {
      AppLogger.debug('A made video could not be read: ${error.runtimeType}');
    }
    return null;
  }

  /// Takes the video with id [id] off the phone.
  Future<void> delete(String id) async {
    final folder = Directory('${(await _folder()).path}/$id');
    if (await folder.exists()) await folder.delete(recursive: true);
  }
}
