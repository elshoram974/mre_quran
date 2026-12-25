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

  group('a source with a lead takes two places', () {
    const lead = Duration(milliseconds: 100);
    const led = FileRecitationSource(
      '/b',
      lead: RecitationLead(
        FileRecitationSource('/a', start: end),
        length: lead,
      ),
    );
    const plain = FileRecitationSource('/c');

    SourceLayout layout() => SourceLayout()
      ..add(plain)
      ..add(led)
      ..add(plain);

    test('indexes are of sources, not of places', () {
      final places = layout();
      expect(
        [for (var p = 0; p < 4; p++) places.at(p)],
        [
          (index: 0, isLead: false),
          (index: 1, isLead: true),
          (index: 1, isLead: false),
          (index: 2, isLead: false),
        ],
      );
      expect(places.placeOf(2), 3);
    });

    test('a position counts the lead as the source\'s beginning', () {
      final places = layout();
      const at = Duration(milliseconds: 40);
      expect(places.positionAt(1, at), at);
      expect(places.positionAt(2, at), at + lead);
      expect(places.positionAt(3, at), at);
      expect(places.target(1, at), (place: 1, position: at));
      expect(places.target(1, at + lead), (place: 2, position: at));
      expect(places.target(2, at), (place: 3, position: at));
    });

    test('dropping the later sources drops their leads', () {
      final places = layout()..truncate(1);
      expect(places.length, 1);
      expect(places.placeOf(1), 1);
    });

    test('sources that differ by their lead are not equal', () {
      expect(led, isNot(const FileRecitationSource('/b')));
    });
  });
}
