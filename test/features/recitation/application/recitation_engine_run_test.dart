import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/application/recitation_engine.dart';

import '../../../helpers/fake_audio_player.dart';

Duration _ms(int ms) => Duration(milliseconds: ms);

/// Ayahs of one surah's recording, each ending where the next begins.
const List<int> _starts = <int>[5000, 8300, 9100, 15000, 21000];

RecitationSource _ayah(
  int i, {
  int? to = 21000,
  bool goesOn = true,
  String file = '/002.mp3',
}) => FileRecitationSource(
  file,
  start: _ms(_starts[i]),
  end: _ms(_starts[i + 1]),
  goesOn: goesOn,
  loadedTo: goesOn && to != null ? _ms(to) : null,
);

void main() {
  late FakeAudioPlayer player;
  late JustAudioRecitationEngine engine;
  late List<(int, int?)> steps;
  late List<Duration?> lengths;
  late List<RecitationEngineState> states;

  /// Runs [body] with an engine over a fresh player; [steps] are the ayahs
  /// told as playing, each with the time it was told.
  void run(void Function(FakeAsync async) body) => fakeAsync((async) {
    player = FakeAudioPlayer();
    engine = JustAudioRecitationEngine(player: player);
    steps = <(int, int?)>[];
    lengths = <Duration?>[];
    states = <RecitationEngineState>[];
    engine.indexStream.listen(
      (i) => steps.add((async.elapsed.inMilliseconds, i)),
    );
    engine.durationStream.listen(lengths.add);
    engine.stateStream.listen(states.add);
    body(async);
    engine.dispose();
    async.flushMicrotasks();
  });

  void load(FakeAsync async, List<RecitationSource> sources) {
    engine.setSource(sources.first);
    async.elapse(_ms(50));
    for (final source in sources.skip(1)) {
      engine.append(source);
    }
    async.flushMicrotasks();
    steps.clear();
  }

  test('ayahs of one recording are heard as one, each told on its time', () {
    run((async) {
      load(async, [for (var i = 0; i < 4; i++) _ayah(i, goesOn: i < 3)]);
      expect(player.audioSources, hasLength(1));
      final from = async.elapsed.inMilliseconds;
      engine.play();
      async.elapse(_ms(17000));

      expect(player.seeks, isEmpty);
      expect(player.heard, [(_ms(5000), _ms(21000))]);
      expect(steps.map((s) => s.$2), [1, 2, 3]);
      for (final (i, step) in steps.indexed) {
        expect(step.$1 - from, closeTo(_starts[i + 1] - 5000, 45));
      }
      expect(states.last, RecitationEngineState.completed);
    });
  });

  test('the times hold at another speed', () {
    run((async) {
      load(async, [for (var i = 0; i < 4; i++) _ayah(i, goesOn: i < 3)]);
      engine.setSpeed(2);
      final from = async.elapsed.inMilliseconds;
      engine.play();
      async.elapse(_ms(9000));
      expect(steps.map((s) => s.$2), [1, 2, 3]);
      for (final (i, step) in steps.indexed) {
        expect(step.$1 - from, closeTo((_starts[i + 1] - 5000) / 2, 45));
      }
    });
  });

  test('an ayah added late is still heard with no join, then told', () {
    run((async) {
      load(async, [_ayah(0)]);
      engine.play();
      async.elapse(_ms(1000));
      engine
        ..append(_ayah(1))
        ..append(_ayah(2));
      async.elapse(_ms(5000));
      expect(player.heard, hasLength(1));
      expect(steps.map((s) => s.$2), [1, 2]);
    });
  });

  test('each ayah has its own place and length', () {
    run((async) {
      load(async, [for (var i = 0; i < 4; i++) _ayah(i, to: null)]);
      Duration? place;
      engine.positionStream.listen((p) => place = p);
      engine.play();
      async.elapse(_ms(3500));
      expect(place, lessThan(_ms(300)));
      expect(lengths.last, _ms(800));
    });
  });

  test('a seek goes to an ayah inside the recording', () {
    run((async) {
      load(async, [for (var i = 0; i < 4; i++) _ayah(i, goesOn: i < 3)]);
      engine
        ..play()
        ..seek(_ms(500), index: 3);
      async.flushMicrotasks();
      expect(player.seeks, [(0, _ms(10500))]);
      expect(steps.last.$2, 3);
      engine.seek(Duration.zero, index: 1);
      async.elapse(_ms(20));
      expect(steps.last.$2, 1);
      // With no ayah named it is the one playing.
      engine.seek(_ms(100));
      async.flushMicrotasks();
      expect(player.seeks.last, (0, _ms(3400)));
    });
  });

  test('an ayah to be repeated from now on stops at its end', () {
    run((async) {
      load(async, [for (var i = 0; i < 4; i++) _ayah(i, goesOn: i < 3)]);
      engine.play();
      async.elapse(_ms(1000));
      engine
        ..removeAfter(0)
        ..append(_ayah(0, goesOn: false))
        ..append(_ayah(1));
      async.elapse(_ms(4000));
      expect(steps.map((s) => s.$2), [1]);
      expect(player.heard.first.$2, _closeTo(8300, 25));
      expect(player.heard.last.$1, _ms(5000));
      async.elapse(_ms(2500));
      expect(steps.map((s) => s.$2), [1, 2]);
    });
  });

  test('with nothing after it the recitation ends where the ayah does', () {
    run((async) {
      load(async, [_ayah(0), _ayah(1)]);
      engine.play();
      async.elapse(_ms(1000));
      engine.removeAfter(0);
      async.elapse(_ms(4000));
      expect(player.playing, isFalse);
      expect(player.heard.single.$2, _closeTo(8300, 25));
      expect(
        states.where((s) => s == RecitationEngineState.completed),
        hasLength(1),
      );
    });
  });

  test('a pause near the end of an ayah stays a pause', () {
    run((async) {
      load(async, [_ayah(0)]);
      engine.play();
      async.elapse(_ms(3280));
      engine.pause();
      async.elapse(_ms(2000));
      expect(states, isNot(contains(RecitationEngineState.completed)));
    });
  });

  test('another surah is another recording', () {
    run((async) {
      load(async, [
        _ayah(3, goesOn: false),
        _ayah(0, file: '/003.mp3'),
        _ayah(1, file: '/003.mp3'),
      ]);
      expect(player.audioSources, hasLength(2));
      engine.play();
      async.elapse(_ms(10000));
      expect(steps.map((s) => s.$2), [1, 2]);
    });
  });

  test('a load while another plays past an end is not stopped by it', () {
    run((async) {
      load(async, [for (var i = 0; i < 4; i++) _ayah(i, goesOn: i < 3)]);
      engine.play();
      async.elapse(_ms(12000));
      engine.setSource(_ayah(1));
      async.elapse(_ms(300));
      expect(player.playing, isTrue);
      expect(player.heard.last.$1, _ms(8300));
      expect(states, isNot(contains(RecitationEngineState.completed)));
    });
  });
}

Matcher _closeTo(int ms, int within) => predicate<Duration>(
  (d) => (d.inMilliseconds - ms).abs() <= within,
  'within $within ms of $ms',
);
