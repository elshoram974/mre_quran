import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mre_quran/features/recitation/application/recitation_engine.dart';

void main() {
  const end = Duration(milliseconds: 8660);
  final uri = Uri.parse('https://example.test/018023.mp3');

  test('a recording that stops early is clipped there', () {
    for (final source in [
      const FileRecitationSource('/clips/018023.mp3', end: end),
      NetworkRecitationSource(uri, end: end),
    ]) {
      final audio = JustAudioRecitationEngine.toAudio(source);
      expect(audio, isA<ClippingAudioSource>());
      expect((audio as ClippingAudioSource).end, end);
      expect(audio.start, isNull);
    }
  });

  test('the second half of a recording is clipped from where it begins', () {
    final audio = JustAudioRecitationEngine.toAudio(
      NetworkRecitationSource(uri, start: end),
    );
    expect((audio as ClippingAudioSource).start, end);
    expect(audio.end, isNull);
    expect(
      NetworkRecitationSource(uri, start: end),
      isNot(NetworkRecitationSource(uri, end: end)),
    );
  });

  test('a file of a changing bit rate is read up to the place asked for', () {
    final audio = JustAudioRecitationEngine.toAudio(
      const FileRecitationSource('/clips/039.mp3', end: end, exactSeek: true),
    );
    final file = (audio as ClippingAudioSource).child as ProgressiveAudioSource;
    expect(
      file.options!.androidExtractorOptions!.mp3Flags,
      AndroidExtractorOptions.flagMp3EnableIndexSeeking,
    );
    expect(
      file.options!.darwinAssetOptions!.preferPreciseDurationAndTiming,
      isTrue,
    );
    expect(
      const FileRecitationSource('/clips/039.mp3', exactSeek: true),
      isNot(const FileRecitationSource('/clips/039.mp3')),
    );
  });

  test('any other is given whole', () {
    expect(
      JustAudioRecitationEngine.toAudio(NetworkRecitationSource(uri)),
      isA<UriAudioSource>(),
    );
  });

  test('sources that stop at other places are not equal', () {
    expect(
      NetworkRecitationSource(uri, end: end),
      isNot(NetworkRecitationSource(uri)),
    );
    expect(
      const FileRecitationSource('/a', end: end),
      isNot(const FileRecitationSource('/a')),
    );
    expect(
      const FileRecitationSource('/a', end: end),
      const FileRecitationSource('/a', end: end),
    );
  });
}
