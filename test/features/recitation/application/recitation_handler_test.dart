import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/application/recitation_handler.dart';
import 'package:mre_quran/features/settings/application/digits_provider.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';

class _Commands implements RecitationCommands {
  final List<String> calls = <String>[];

  @override
  Future<void> resume() async => calls.add('resume');
  @override
  Future<void> pause() async => calls.add('pause');
  @override
  Future<void> next() async => calls.add('next');
  @override
  Future<void> previous() async => calls.add('previous');
  @override
  Future<void> seekInQueue(Duration position) async =>
      calls.add('seek $position');
  @override
  Future<void> stop() async => calls.add('stop');
  @override
  Future<void> setSpeed(double speed) async => calls.add('speed $speed');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final reciter = RecitersCatalogue.byId('alafasy')!;
  const queue = RecitationQueue(<RecitationItem>[]);
  final ar = RecitationLabels(
    languageCode: 'ar',
    surahName: (_) => 'البقرة',
    formatNumber: (n) => formatDigits(n, arabic: true),
  );
  final en = RecitationLabels(
    languageCode: 'en',
    surahName: (_) => 'Al-Baqarah',
    formatNumber: (n) => formatDigits(n, arabic: false),
  );

  test('titles in Arabic with Arabic digits, in English with Western', () {
    final ayah = RecitationItem(reciter: reciter, surah: 2, ayah: 255);
    expect(ar.title(ayah), 'سورة البقرة · آية ٢٥٥');
    expect(en.title(ayah), 'Surah Al-Baqarah · Ayah 255');
    // The basmala that opens ayah 1 is not named: it is the same item.
    final first = RecitationItem(
      reciter: reciter,
      surah: 2,
      ayah: 1,
      hasBasmala: true,
    );
    expect(ar.title(first), 'سورة البقرة · آية ١');
    expect(en.title(first), 'Surah Al-Baqarah · Ayah 1');
    expect(
      RecitationLabels(
        languageCode: 'ar',
        surahName: (_) => 'x',
        formatNumber: (n) => formatDigits(n, arabic: false),
      ).title(ayah),
      'سورة x · آية 255',
    );
  });

  test('the notification channel is named from the ARB files', () {
    expect(RecitationLabels.channelName('ar'), 'تلاوة القرآن');
    expect(RecitationLabels.channelName('en'), 'Quran recitation');
  });

  test('the album is the playlist, else the reading', () {
    expect(ar.album(queue, reciter), 'حفص عن عاصم');
    expect(en.album(const RecitationQueue([], title: 'Mine'), reciter), 'Mine');
  });

  test('the media item carries the display data', () {
    final media = recitationMediaItem(
      RecitationItem(reciter: reciter, surah: 2, ayah: 255),
      labels: en,
      queue: queue,
      juz: 3,
      duration: const Duration(seconds: 7),
    );
    expect(media.artist, 'Mishary Alafasy · Juz 3');
    expect(media.duration, const Duration(seconds: 7));
    expect(media.extras, {
      'artist': media.artist,
      'surah': 2,
      'ayah': 255,
      'reciter': 'alafasy',
      'juz': 3,
    });
  });

  test('an error is its own state, not a pause', () {
    final handler = RecitationHandler()
      ..showPlayback(
        processing: AudioProcessingState.error,
        playing: false,
        position: Duration.zero,
      );
    expect(
      handler.playbackState.value.processingState,
      AudioProcessingState.error,
    );
    expect(handler.playbackState.value.playing, isFalse);
  });

  test('the state has the four controls and seek', () {
    final handler = RecitationHandler()
      ..showPlayback(
        processing: AudioProcessingState.ready,
        playing: true,
        position: Duration.zero,
      );
    final state = handler.playbackState.value;
    expect(state.controls, [
      MediaControl.skipToPrevious,
      MediaControl.pause,
      MediaControl.skipToNext,
      MediaControl.stop,
    ]);
    expect(state.systemActions, {MediaAction.seek});
    handler.showPlayback(
      processing: AudioProcessingState.ready,
      playing: false,
      position: Duration.zero,
    );
    expect(handler.playbackState.value.controls[1], MediaControl.play);
  });

  test('buttons go to the commands', () async {
    final commands = _Commands();
    final handler = RecitationHandler()..commands = commands;
    await handler.play();
    await handler.pause();
    await handler.skipToNext();
    await handler.skipToPrevious();
    await handler.seek(const Duration(seconds: 1));
    await handler.setSpeed(1.5);
    await handler.stop();
    expect(commands.calls, [
      'resume',
      'pause',
      'next',
      'previous',
      'seek 0:00:01.000000',
      'speed 1.5',
      'stop',
    ]);
  });

  test(
    'swiping the app away leaves it playing, or paused with its notification',
    () async {
      final commands = _Commands();
      final handler = RecitationHandler()
        ..commands = commands
        ..showPlayback(
          processing: AudioProcessingState.ready,
          playing: true,
          position: Duration.zero,
        );
      await handler.onTaskRemoved();
      expect(commands.calls, isEmpty);
      expect(handler.playbackState.value.playing, isTrue);

      handler.showPlayback(
        processing: AudioProcessingState.ready,
        playing: false,
        position: Duration.zero,
      );
      await handler.onTaskRemoved();
      expect(commands.calls, isEmpty, reason: 'a paused one can be resumed');
      expect(
        handler.playbackState.value.processingState,
        AudioProcessingState.ready,
      );
    },
  );

  test('stop asks the controller and leaves the state idle', () async {
    final commands = _Commands();
    final handler = RecitationHandler()
      ..commands = commands
      ..showPlayback(
        processing: AudioProcessingState.ready,
        playing: true,
        position: Duration.zero,
      );
    await handler.stop();
    expect(commands.calls, ['stop']);
    expect(
      handler.playbackState.value.processingState,
      AudioProcessingState.idle,
    );
  });

  test('the notification has an explicit stop control', () {
    final handler = RecitationHandler()
      ..showPlayback(
        processing: AudioProcessingState.ready,
        playing: false,
        position: Duration.zero,
      );
    expect(handler.playbackState.value.controls, contains(MediaControl.stop));
  });

  test('clearItem removes the item from the notification', () {
    final handler = RecitationHandler()
      ..showItem(
        RecitationItem(reciter: reciter, surah: 2, ayah: 1),
        labels: ar,
        queue: queue,
      );
    expect(handler.mediaItem.value, isNotNull);
    handler.clearItem();
    expect(handler.mediaItem.value, isNull);
  });
}
