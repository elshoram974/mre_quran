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
  static const String _favourite = 'favourite';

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
  /// [still]. Pictures and films of the person's own are kept with it, so
  /// the video can still be changed when theirs are gone.
  Future<MadeVideo> keep(
    String draft, {
    required AyahVideoDesign design,
    required Uint8List still,
    required Duration length,
    required DateTime at,
  }) async {
    final folder = File(draft).parent;
    await File('${folder.path}/$_still').writeAsBytes(still);
    final kept = await _withOwn(folder, design);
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

  /// [design] with the person's own pictures and films copied into [folder]
  /// and named from there, so they outlive what they were picked from.
  Future<AyahVideoDesign> _withOwn(
    Directory folder,
    AyahVideoDesign design,
  ) async {
    final scene = design.scene;
    if (scene is! OwnScene) return design;
    // The same film cut twice is kept once.
    final names = <String, String>{};
    for (final clip in scene.clips) {
      if (names.containsKey(clip.path)) continue;
      final file = clip.path.split(Platform.pathSeparator).last;
      if (clip.path == '${folder.path}/$file') {
        names[clip.path] = file;
        continue;
      }
      final dot = file.lastIndexOf('.');
      final name =
          'own-${clip.path.hashCode}${dot < 0 ? '' : file.substring(dot)}';
      names[clip.path] = name;
      final copy = File('${folder.path}/$name');
      if (!await copy.exists()) await File(clip.path).copy(copy.path);
    }
    return design.copyWith(
      scene: OwnScene([
        for (final clip in scene.clips) clip.at(names[clip.path]!),
      ]),
    );
  }

  /// How many drafts are kept; the oldest give way.
  static const int mostDrafts = 10;

  /// Keeps [design] as the draft [id], as it stood [at], with its [still]
  /// when there is one.
  Future<void> saveDraft(
    String id, {
    required AyahVideoDesign design,
    required DateTime at,
    Uint8List? still,
  }) async {
    final folder = Directory('${(await _folder()).path}/$id');
    await folder.create(recursive: true);
    if (still != null) {
      await File('${folder.path}/$_still').writeAsBytes(still);
    }
    final kept = await _withOwn(folder, design);
    await File('${folder.path}/$_design').writeAsString(
      jsonEncode({
        'draft': true,
        'madeAt': at.toUtc().toIso8601String(),
        'ms': 0,
        'design': kept.toJson(),
      }),
      flush: true,
    );
    // What was taken out of it goes.
    if (kept.scene case final OwnScene own) {
      final used = {for (final clip in own.clips) clip.path};
      await for (final file in folder.list()) {
        final name = file.path.split(Platform.pathSeparator).last;
        if (name.startsWith('own-') && !used.contains(name)) {
          await file.delete();
        }
      }
    }
    for (final old in (await drafts()).skip(mostDrafts)) {
      await delete(old.id);
    }
  }

  /// The drafts, the newest first.
  Future<List<VideoDraft>> drafts() async {
    final folder = await _folder();
    if (!await folder.exists()) return const [];
    final drafts = <VideoDraft>[
      await for (final entry in folder.list())
        if (entry is Directory &&
            isDraftId(entry.path.split(Platform.pathSeparator).last))
          if (await _read(entry) case final read?)
            (
              id: read.id,
              savedAt: read.madeAt,
              design: read.design,
              still: read.still,
            ),
    ];
    return drafts..sort((a, b) => b.savedAt.compareTo(a.savedAt));
  }

  /// The videos on the phone, the newest first.
  Future<List<MadeVideo>> all() async {
    final folder = await _folder();
    if (!await folder.exists()) return const [];
    final videos = <MadeVideo>[
      await for (final entry in folder.list())
        if (entry is Directory &&
            !isDraftId(entry.path.split(Platform.pathSeparator).last))
          ?await _read(entry),
    ];
    return videos..sort(
      (a, b) => a.favourite == b.favourite
          ? b.madeAt.compareTo(a.madeAt)
          : (a.favourite ? -1 : 1),
    );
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
            scene: OwnScene([
              for (final clip in own.clips)
                clip.at('${folder.path}/${clip.path}'),
            ]),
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
          favourite: await File('${folder.path}/$_favourite').exists(),
        );
      }
    } on Object catch (error) {
      AppLogger.debug('A made video could not be read: ${error.runtimeType}');
    }
    return null;
  }

  /// Marks the video with id [id] as a favourite, or no longer.
  Future<void> setFavourite(String id, {required bool favourite}) async {
    final mark = File('${(await _folder()).path}/$id/$_favourite');
    if (favourite) {
      if (await mark.parent.exists()) await mark.create();
    } else if (await mark.exists()) {
      await mark.delete();
    }
  }

  /// Takes the video with id [id] off the phone.
  Future<void> delete(String id) async {
    final folder = Directory('${(await _folder()).path}/$id');
    if (await folder.exists()) await folder.delete(recursive: true);
  }
}
