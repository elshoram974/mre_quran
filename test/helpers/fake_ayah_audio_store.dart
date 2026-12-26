import 'dart:async';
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

  /// Every [probe], as the address asked.
  final List<String> probes = <String>[];

  /// Takes a probe's place: the server answers though [failure] is set.
  void Function(Uri url)? onProbe;

  @override
  Future<void> probe(Uri url) async {
    probes.add(url.toString());
    if (onProbe case final answer?) return answer(url);
    final fail = failure;
    if (fail != null) throw AyahAudioException(fail);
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

  /// Size of every saved file, unless [sizes] says otherwise.
  int bytesPerFile = 1000;

  /// Sizes of some saved keys.
  final Map<String, int> sizes = <String, int>{};

  /// When a saved key was last used; the default is [now].
  final Map<String, DateTime> usedAt = <String, DateTime>{};

  /// The time "now" for [usedAt] and [trimOlderThan].
  DateTime now = DateTime(2026, 12, 9, 12);

  /// Every [trim] request: the cap and the reciters kept.
  final List<(int, Set<String>, Duration)> trims = [];

  /// How many times [reciters] was asked.
  int listings = 0;

  /// When set, [reciters] throws.
  bool failListing = false;

  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  /// Adds saved files `1..count` of [surah] for [reciterId].
  void put(String reciterId, int surah, int count, {DateTime? used}) {
    for (var ayah = 1; ayah <= count; ayah++) {
      final k = key(reciterId, surah, ayah);
      saved.add(k);
      if (used != null) usedAt[k] = used;
    }
  }

  int _size(String k) => sizes[k] ?? bytesPerFile;
  DateTime _used(String k) => usedAt[k] ?? now;

  Iterable<List<String>> get _parts => saved.map((k) => k.split('/'));

  @override
  Future<List<StoredReciter>> reciters() async {
    listings++;
    if (failListing) throw StateError('listing failed');
    final ids = <String>{for (final p in _parts) p[0]}.toList()..sort();
    return [
      for (final id in ids)
        () {
          final keys = saved.where((k) => k.startsWith('$id/')).toList();
          return StoredReciter(
            reciterId: id,
            files: keys.length,
            bytes: keys.fold(0, (sum, k) => sum + _size(k)),
            lastUsed: keys.map(_used).reduce((a, b) => a.isAfter(b) ? a : b),
          );
        }(),
    ];
  }

  @override
  Future<List<StoredSurah>> surahs(String reciterId) async {
    final numbers = <int>{
      for (final p in _parts)
        if (p[0] == reciterId) int.parse(p[1]),
    }.toList()..sort();
    return [
      for (final n in numbers)
        () {
          final keys = saved.where((k) => k.startsWith('$reciterId/$n/'));
          return StoredSurah(
            surah: n,
            files: keys.length,
            bytes: keys.fold(0, (sum, k) => sum + _size(k)),
            lastUsed: keys.map(_used).reduce((a, b) => a.isAfter(b) ? a : b),
          );
        }(),
    ];
  }

  @override
  Future<int> totalBytes() async =>
      saved.fold<int>(0, (sum, k) => sum + _size(k));

  /// Every [deleteSurah], as `reciter/surah`.
  final List<String> deletedSurahs = <String>[];

  /// Every [deleteReciter].
  final List<String> deletedReciters = <String>[];

  /// How many times [deleteAll] was called.
  int deletedAll = 0;

  @override
  Future<void> deleteSurah(String reciterId, int surah) async {
    deletedSurahs.add('$reciterId/$surah');
    saved.removeWhere((k) => k.startsWith('$reciterId/$surah/'));
    _changes.add(null);
  }

  @override
  Future<void> deleteReciter(String reciterId) async {
    deletedReciters.add(reciterId);
    saved.removeWhere((k) => k.startsWith('$reciterId/'));
    _changes.add(null);
  }

  @override
  Future<void> deleteAll() async {
    deletedAll++;
    saved.clear();
    _changes.add(null);
  }

  @override
  Future<int> trim(
    int maxBytes, {
    Set<String> keepReciters = const {},
    Duration keepRecent = Duration.zero,
    bool Function(String reciterId, int surah, int ayah)? pinned,
  }) async {
    trims.add((maxBytes, keepReciters, keepRecent));
    final free = saved.where((k) => !_pinned(pinned, k)).toList();
    var total = free.fold<int>(0, (sum, k) => sum + _size(k));
    var freed = 0;
    final order =
        free.where((k) => !keepReciters.contains(k.split('/')[0])).toList()
          ..sort((a, b) => _used(a).compareTo(_used(b)));
    for (final k in order) {
      if (total <= maxBytes) break;
      saved.remove(k);
      total -= _size(k);
      freed += _size(k);
    }
    if (freed > 0) _changes.add(null);
    return freed;
  }

  @override
  Future<int> trimOlderThan(
    Duration age, {
    bool Function(String reciterId, int surah, int ayah)? pinned,
  }) async {
    final limit = now.subtract(age);
    var freed = 0;
    for (final k in saved.toList()) {
      if (!_used(k).isBefore(limit) || _pinned(pinned, k)) continue;
      saved.remove(k);
      freed += _size(k);
    }
    if (freed > 0) _changes.add(null);
    return freed;
  }

  bool _pinned(bool Function(String, int, int)? pinned, String k) {
    final p = k.split('/');
    return pinned?.call(p[0], int.parse(p[1]), int.parse(p[2])) ?? false;
  }

  @override
  Future<Set<(int, int)>> savedFiles(String reciterId) async => {
    for (final p in _parts)
      if (p[0] == reciterId) (int.parse(p[1]), int.parse(p[2])),
  };

  @override
  void refresh() => _changes.add(null);

  @override
  Future<void> deleteFiles(String reciterId, Iterable<(int, int)> files) async {
    for (final (surah, ayah) in files) {
      saved.remove(key(reciterId, surah, ayah));
    }
    _changes.add(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}
