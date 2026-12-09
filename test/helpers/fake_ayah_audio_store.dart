import 'dart:io';

import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_store.dart';

/// An [AyahAudioStore] in memory: "saved" files are only paths.
class FakeAyahAudioStore implements AyahAudioStore {
  /// Keys `reciter/surah/ayah` that are saved.
  final Set<String> saved = <String>{};

  /// Every [save] request, as `reciter/surah/ayah`.
  final List<String> saves = <String>[];

  /// Every [markUsed], as `reciter/surah/ayah`.
  final List<String> used = <String>[];

  /// When set, [save] throws it instead of saving.
  AyahAudioFailure? failure;

  static String key(String reciterId, int surah, int ayah) =>
      '$reciterId/$surah/$ayah';

  /// Real files for some saved keys, so their size can be read.
  final Map<String, File> realFiles = <String, File>{};

  @override
  Future<File?> fileOf(String reciterId, int surah, int ayah) async {
    final k = key(reciterId, surah, ayah);
    if (!saved.contains(k)) return null;
    return realFiles[k] ?? File('/saved/$k.mp3');
  }

  @override
  Future<File> save(
    String reciterId,
    int surah,
    int ayah,
    Uri url, {
    AyahAudioToken? token,
    void Function(double progress)? onProgress,
  }) async {
    final k = key(reciterId, surah, ayah);
    saves.add(k);
    if (token?.isCancelled ?? false) {
      throw const AyahAudioException(AyahAudioFailure.cancelled);
    }
    final fail = failure;
    if (fail != null) throw AyahAudioException(fail);
    saved.add(k);
    return File('/saved/$k.mp3');
  }

  /// Every [delete], as `reciter/surah/ayah`.
  final List<String> deleted = <String>[];

  @override
  Future<void> delete(String reciterId, int surah, int ayah) async {
    final k = key(reciterId, surah, ayah);
    deleted.add(k);
    saved.remove(k);
  }

  @override
  Future<void> markUsed(String reciterId, int surah, int ayah) async =>
      used.add(key(reciterId, surah, ayah));

  /// How many times [savedCounts] was asked.
  int scans = 0;

  @override
  Future<Map<int, int>> savedCounts(String reciterId) async {
    scans++;
    final counts = <int, int>{};
    for (final k in saved) {
      final parts = k.split('/');
      if (parts[0] != reciterId) continue;
      counts.update(int.parse(parts[1]), (n) => n + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}
