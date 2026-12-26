import 'dart:convert';
import 'dart:io';

import '../domain/heard_ranges.dart';

/// What was heard of one recording and kept: the bytes in a file beside where
/// the whole recording will be saved, and which of them they are (D-252).
///
/// When the last missing byte arrives the file becomes the saved recording.
class HeardFile {
  HeardFile._(this.target, this.length, this.ranges);

  /// The end of the name of the bytes heard so far.
  static const String suffix = '.heard';

  /// The end of the name of the note of which bytes they are.
  static const String noteSuffix = '.heard.json';

  /// Opens what is kept for the recording to be saved as [target].
  static Future<HeardFile> open(File target) async {
    final note = File('${target.path}$noteSuffix');
    try {
      if (await File('${target.path}$suffix').exists()) {
        if (jsonDecode(await note.readAsString()) case {
          'length': final int length,
          'runs': final List<Object?> runs,
        }) {
          return HeardFile._(
            target,
            length,
            HeardRanges([
              for (final run in runs)
                if (run case [final int start, final int end])
                  (start: start, end: end),
            ]),
          );
        }
      }
    } on FileSystemException {
      // No note: nothing is known to be kept.
    } on FormatException {
      // A note cut off while it was written: start again.
    }
    return HeardFile._(target, null, HeardRanges());
  }

  /// Where the whole recording is saved.
  final File target;

  /// The recording's size, once a host has said it.
  int? length;

  /// Which bytes are kept.
  HeardRanges ranges;

  /// Whether the whole recording was saved.
  bool get isComplete => _complete;
  bool _complete = false;

  Future<void> _writing = Future<void>.value();

  File get _bytes => File('${target.path}$suffix');

  /// The kept bytes from [start] up to [end].
  Stream<List<int>> read(int start, int end) =>
      (_complete ? target : _bytes).openRead(start, end);

  /// Keeps [chunk], which begins at [offset] of the recording. Calls made at
  /// once are written one after another.
  Future<void> write(int offset, List<int> chunk) =>
      _writing = _writing.then((_) => _write(offset, chunk), onError: (_) {});

  Future<void> _write(int offset, List<int> chunk) async {
    if (_complete || length == null) return;
    await _bytes.parent.create(recursive: true);
    // Append mode is the one that neither truncates nor forbids seeking back.
    final file = await _bytes.open(mode: FileMode.append);
    try {
      await file.setPosition(offset);
      await file.writeFrom(chunk);
    } finally {
      await file.close();
    }
    ranges = ranges.add((start: offset, end: offset + chunk.length));
  }

  /// Writes down what is kept, or saves the recording when it is all there.
  /// True when this call saved it.
  Future<bool> flush() async {
    await _writing;
    final size = length;
    if (_complete || size == null || ranges.runs.isEmpty) return false;
    final note = File('${target.path}$noteSuffix');
    if (ranges.covers(size)) {
      await _bytes.rename(target.path);
      _complete = true;
      if (await note.exists()) await note.delete();
      return true;
    }
    await note.writeAsString(
      jsonEncode({
        'length': size,
        'runs': [
          for (final run in ranges.runs) [run.start, run.end],
        ],
      }),
    );
    return false;
  }
}
