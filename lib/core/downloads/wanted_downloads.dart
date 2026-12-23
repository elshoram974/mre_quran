import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../diagnostics/app_logger.dart';
import 'checked_downloads.dart';
import 'download_job.dart';

/// A download the person asked for and that is not all here: an adhan voice or
/// a whole tafsir. The system forgets one it gave up on or that was swiped
/// away with the app, so it is written down until it is here or stopped.
class Wanted {
  /// Creates the request.
  const Wanted({
    required this.key,
    required this.group,
    required this.files,
    required this.notice,
    this.headers = const {},
    this.ids = const [],
    this.round = 1,
  });

  /// What names it, such as `adhan-madinah`.
  final String key;

  /// Its download group.
  final String group;

  /// Each file as its sources, the preferred one first.
  final List<List<CheckedFile>> files;

  /// The words of the notification.
  final DownloadNotice notice;

  /// Sent with each request.
  final Map<String, String> headers;

  /// The downloads it was last handed over as.
  final List<String> ids;

  /// How many times it was handed over: which source is next.
  final int round;

  Map<String, Object?> _toJson() => {
    'key': key,
    'group': group,
    'files': [
      for (final sources in files)
        [
          for (final file in sources)
            {'url': '${file.url}', 'path': file.path, 'sha256': file.sha256},
        ],
    ],
    'notice': [notice.title, notice.body, notice.errorTitle, notice.errorBody],
    'headers': headers,
    'ids': ids,
    'round': round,
  };

  static Wanted _fromJson(Map<String, Object?> json) {
    final words = (json['notice']! as List<Object?>).cast<String>();
    return Wanted(
      key: json['key']! as String,
      group: json['group']! as String,
      files: [
        for (final sources in json['files']! as List<Object?>)
          [
            for (final file
                in (sources! as List<Object?>).cast<Map<String, Object?>>())
              (
                url: Uri.parse(file['url'] as String),
                path: file['path'] as String,
                sha256: file['sha256'] as String,
              ),
          ],
      ],
      notice: (
        title: words[0],
        body: words[1],
        errorTitle: words[2],
        errorBody: words[3],
      ),
      headers: (json['headers']! as Map).cast<String, String>(),
      ids: (json['ids']! as List<Object?>).cast<String>(),
      round: json['round']! as int,
    );
  }
}

/// Keeps each [Wanted] as a file under the app support directory: the engine
/// that reads it with the app closed has no preferences.
class WantedDownloads {
  /// Creates the list; [job] looks at it while the app is closed. Tests pass
  /// [support].
  WantedDownloads({required this.job, Future<Directory> Function()? support})
    : support = support ?? getApplicationSupportDirectory;

  /// Android's download job.
  final DownloadJob job;

  /// The app support directory.
  final Future<Directory> Function() support;

  Future<Directory> _folder() async =>
      Directory('${(await support()).path}/downloads');

  /// Writes [wanted] down, over what was there for its key.
  Future<void> keep(Wanted wanted) async {
    try {
      final folder = await _folder();
      await folder.create(recursive: true);
      final file = File('${folder.path}/${wanted.key}.json');
      final part = File('${file.path}.part');
      await part.writeAsString(jsonEncode(wanted._toJson()), flush: true);
      await part.rename(file.path);
      await job.keep();
    } on Object catch (error) {
      AppLogger.debug('Download request not kept: ${error.runtimeType}');
    }
  }

  /// Forgets the request named [key]: it is here, or the person stopped it.
  Future<void> forget(String key) async {
    try {
      final file = File('${(await _folder()).path}/$key.json');
      if (await file.exists()) await file.delete();
    } on Object catch (error) {
      AppLogger.debug('Download request not forgotten: ${error.runtimeType}');
    }
  }

  /// Every request written down.
  Future<List<Wanted>> all() async {
    final found = <Wanted>[];
    try {
      final folder = await _folder();
      if (!await folder.exists()) return found;
      await for (final entry in folder.list()) {
        if (entry is! File || !entry.path.endsWith('.json')) continue;
        try {
          found.add(
            Wanted._fromJson(
              jsonDecode(await entry.readAsString()) as Map<String, Object?>,
            ),
          );
        } on Object catch (error) {
          AppLogger.debug('Download request unread: ${error.runtimeType}');
        }
      }
    } on Object catch (error) {
      AppLogger.debug('Download requests unread: ${error.runtimeType}');
    }
    return found;
  }
}

/// Asks the system again for what was asked for and it no longer holds; run
/// when the app opens and by Android's download job. Asks for no permission.
/// Says whether anything is still to come.
///
/// [hearsCancel] is false where the system also reports as cancelled what it
/// drops itself (iOS).
Future<bool> carryOnWanted(
  WantedDownloads wanted,
  CheckedDownloads downloads, {
  bool? hearsCancel,
}) async {
  var waiting = false;
  final requests = await wanted.all();
  for (final group in {for (final request in requests) request.group}) {
    final cancelled = <String>{};
    final events = downloads.events(group).listen((event) {
      if (event.end == FileEnd.cancelled) cancelled.add(event.id);
    });
    try {
      final held = await downloads.pending(group);
      // What happened while the app was closed is told as the list is read.
      await Future<void>.delayed(Duration.zero);
      final support = (await wanted.support()).path;
      for (final request in requests.where((r) => r.group == group)) {
        final mine = [
          for (final sources in request.files)
            for (final file in sources) ?held[file.path],
        ];
        if ((hearsCancel ?? !Platform.isIOS) &&
            request.ids.any(cancelled.contains)) {
          await wanted.forget(request.key);
          await downloads.cancel(mine);
          continue;
        }
        final missing = <List<CheckedFile>>[];
        for (final sources in request.files) {
          var here = false;
          for (final file in sources) {
            here =
                here ||
                await keepChecked(File('$support/${file.path}'), file.sha256);
          }
          if (!here) missing.add(sources);
        }
        if (missing.isEmpty) {
          await wanted.forget(request.key);
          continue;
        }
        waiting = true;
        final next = [
          for (final sources in missing)
            if (!sources.any((file) => held.containsKey(file.path)))
              sources[request.round % sources.length],
        ];
        if (next.isEmpty) continue;
        final ids = await downloads.start(
          group,
          next,
          request.notice,
          headers: request.headers,
        );
        await wanted.keep(
          Wanted(
            key: request.key,
            group: group,
            files: request.files,
            notice: request.notice,
            headers: request.headers,
            ids: [...mine, ...ids.values],
            round: request.round + 1,
          ),
        );
      }
    } on Object catch (error) {
      AppLogger.debug('Download carry-on failed: ${error.runtimeType}');
      waiting = true;
    } finally {
      unawaited(events.cancel());
    }
  }
  return waiting;
}

/// Provides the [WantedDownloads]. Tests override it.
final wantedDownloadsProvider = Provider<WantedDownloads>(
  (ref) => WantedDownloads(job: ref.watch(downloadJobProvider)),
);
