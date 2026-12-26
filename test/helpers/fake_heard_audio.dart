import 'package:mre_quran/features/recitation/data/heard_audio.dart';
import 'package:mre_quran/features/recitation/domain/kept_parts.dart';

/// Stands in for what the player keeps of what was heard.
class FakeHeardAudio implements HeardAudio {
  /// Creates it with [free] bytes left on the phone (null when unknown).
  FakeHeardAudio({this.free});

  /// What is kept.
  final List<HeardRecording> kept = <HeardRecording>[];

  /// The bytes free on the phone.
  int? free;

  /// Every cap it was given.
  final List<int> caps = <int>[];

  /// Keeps [bytes] of [url].
  void keep(
    Uri url, {
    int bytes = 1024,
    bool complete = true,
    DateTime? at,
    List<ByteRange>? ranges,
    int? length,
  }) => kept.add((
    url: url,
    bytes: bytes,
    complete: complete,
    lastUsed: at ?? DateTime.now(),
    ranges: ranges ?? [(start: 0, end: bytes)],
    length: length ?? (complete ? bytes : null),
  ));

  @override
  Future<void> configure(int capBytes) async => caps.add(capBytes);

  @override
  Future<List<HeardRecording>> recordings() async => List.of(kept);

  @override
  Future<int?> freeBytes() async => free;

  @override
  Future<void> remove(Uri url) async => kept.removeWhere((r) => r.url == url);

  @override
  Future<void> clear() async => kept.clear();
}
