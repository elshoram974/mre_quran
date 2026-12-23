import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/services.dart';
import 'package:meta/meta.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../domain/mushaf_edition.dart';
import 'svg_manifest_parser.dart';
import 'svg_page_store.dart';

/// Unpacks a part of a printed Mushaf as soon as the system has it, so
/// nothing is left to unpack when the app next opens.
///
/// The system downloader calls it, also with the app closed: on Android in
/// an engine of its own that has no plugins, so the folder comes with the
/// task ([Task.metaData], the app support directory). What it cannot unpack
/// stays for the app, which unpacks it when it next runs.
@pragma('vm:entry-point')
Future<void> unpackArrivedPart(TaskStatusUpdate update) async {
  if (update.status == TaskStatus.canceled) {
    // iOS also reports what the system drops when the app is swiped away as
    // cancelled.
    if (Platform.isIOS) return;
    try {
      await forgetStoppedPart(update, Directory(update.task.metaData));
    } on Object catch (error) {
      AppLogger.debug('Stopped download not forgotten: ${error.runtimeType}');
    }
    return;
  }
  if (update.status != TaskStatus.complete) return;
  try {
    // iOS runs this inside the app, whose folder may have moved since the
    // download was asked for.
    final support = Platform.isIOS
        ? await getApplicationSupportDirectory()
        : Directory(update.task.metaData);
    final edition = editionOfFolder(update.task.directory);
    if (edition == null || support.path.isEmpty) return;
    final manifest = SvgManifestParser.parse(
      await rootBundle.loadString(edition.manifestAsset),
    );
    await SvgPageStore(
      root: () async => support,
      manifest: () async => manifest,
    ).install(keepUnlisted: true);
  } on Object catch (error) {
    AppLogger.debug('Background unpack failed: ${error.runtimeType}');
  }
}

/// Forgets the request a cancelled part belongs to, so a download stopped
/// from its notification with the app closed is not asked for again. A part
/// of an earlier request says nothing. The system can also call a part
/// cancelled when the connection drops under it, so one whose server cannot
/// be [reachable] keeps the request.
@visibleForTesting
Future<void> forgetStoppedPart(
  TaskStatusUpdate update,
  Directory support, {
  Future<bool> Function(Uri uri) reachable = _resolves,
}) async {
  final edition = editionOfFolder(update.task.directory);
  if (edition == null || support.path.isEmpty) return;
  final store = SvgPageStore(
    root: () async => support,
    manifest: () async => SvgManifestParser.parse(
      await rootBundle.loadString(edition.manifestAsset),
    ),
  );
  if (await store.wantedRequest() != update.task.displayName) return;
  if (!await reachable(Uri.parse(update.task.url))) return;
  // Carried on again while the server was looked up: that request stays.
  if (await store.wantedRequest() != update.task.displayName) return;
  await store.setWanted(null);
}

Future<bool> _resolves(Uri uri) async {
  try {
    final found = await InternetAddress.lookup(uri.host)
        .timeout(const Duration(seconds: 5));
    return found.isNotEmpty;
  } on Object {
    return false;
  }
}

/// The edition whose download's parts go to [folder]; null when none does.
MushafEdition? editionOfFolder(String folder) {
  for (final edition in MushafEditions.all) {
    if (folder.split('/').contains(edition.id)) return edition;
  }
  return null;
}
