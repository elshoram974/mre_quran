import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/domain/queue_timeline.dart';
import 'package:mre_quran/features/recitation/application/recitation_handler.dart';
import 'package:mre_quran/features/recitation/domain/sleep_timer.dart';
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
  Future<void> nextSection() async => calls.add('next');
  @override
  Future<void> previousSection() async => calls.add('previous');
  @override
  Future<void> skipBy(Duration by) async => calls.add('skip ${by.inSeconds}');
  @override
  Duration get skipStep => recitationSkip;
  @override
  Future<void> seekInSurah(Duration position) async =>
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

  test('the title is the surah, in the app language, never the ayah', () {
    final ayah = RecitationItem(reciter: reciter, surah: 2, ayah: 255);
    expect(ar.title(ayah), 'سورة البقرة');
    expect(en.title(ayah), 'Surah Al-Baqarah');
  });

  test('the notification channel is named from the ARB files', () {
    expect(RecitationLabels.channelName('ar'), 'تلاوة القرآن');
    expect(RecitationLabels.channelName('en'), 'Quran recitation');
  });

  test('a sleep timer says when it stops, before the reciter', () {
    final timed = RecitationLabels(
      languageCode: 'ar',
      surahName: (_) => 'البقرة',
      formatNumber: (n) => formatDigits(n, arabic: true),
      formatTime: (at) => '${at.hour}:${at.minute}',
    );
    final at = DateTime(2026, 1, 1, 23, 45);
    final minutes = SleepTimerState(
      spec: SleepTimerSpec.minutes(20),
      remaining: const Duration(minutes: 20),
      endsAt: at,
    );
    expect(timed.sleep(minutes), 'يتوقف 23:45 · ٢٠ دقيقة متبقية');
    expect(ar.sleep(minutes), '٢٠ دقيقة متبقية');
    expect(
      timed.sleep(SleepTimerState(spec: SleepTimerSpec.endOfSurah, endsAt: at)),
      'يتوقف نحو 23:45 · حتى نهاية السورة',
    );
    expect(
      timed.sleep(const SleepTimerState(spec: SleepTimerSpec.endOfSurah)),
      'حتى نهاية السورة',
    );
    final item = recitationMediaItem(
      RecitationItem(reciter: reciter, surah: 2, ayah: 1),
      labels: timed,
      queue: queue,
      sleepNote: timed.sleep(minutes),
    );
    expect(item.artist, startsWith('يتوقف 23:45'));
    expect(item.artist, endsWith(reciter.name('ar')));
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

  List<MediaAction> actions(RecitationHandler handler) => [
    for (final control in handler.playbackState.value.controls) control.action,
  ];

  void play(RecitationHandler handler, {bool playing = true}) =>
      handler.showPlayback(
        processing: AudioProcessingState.ready,
        playing: playing,
        position: Duration.zero,
      );

  test('Android: previous, back, play or pause, next, stop and seek', () {
    final handler = RecitationHandler(apple: false);
    play(handler);
    expect(actions(handler), [
      MediaAction.skipToPrevious,
      MediaAction.rewind,
      MediaAction.pause,
      MediaAction.skipToNext,
      MediaAction.stop,
    ]);
    final state = handler.playbackState.value;
    // Collapsed: previous, play or pause, next.
    expect(state.androidCompactActionIndices, [0, 2, 3]);
    expect(state.systemActions, {MediaAction.seek});
    play(handler, playing: false);
    expect(actions(handler)[2], MediaAction.play);
  });

  test('iOS: the track buttons and no skip buttons, which would hide them', () {
    final handler = RecitationHandler(apple: true);
    play(handler);
    expect(actions(handler), [
      MediaAction.skipToPrevious,
      MediaAction.pause,
      MediaAction.skipToNext,
      MediaAction.stop,
    ]);
    expect(handler.playbackState.value.systemActions, {MediaAction.seek});
  });

  test('the buttons are named in the app language', () {
    final handler = RecitationHandler(apple: false)
      ..showItem(
        RecitationItem(reciter: reciter, surah: 2, ayah: 1),
        labels: ar,
        queue: queue,
      );
    play(handler);
    expect(
      [for (final c in handler.playbackState.value.controls) c.label],
      ['السابق', 'ارجع ١٠ ثوانٍ', 'إيقاف مؤقت', 'التالي', 'إيقاف'],
    );
  });

  test('the foreground is released once, when playback goes idle', () {
    var released = 0;
    final handler = RecitationHandler(
      apple: false,
      releaseForeground: () async => released++,
    );
    void idle() => handler.showPlayback(
      processing: AudioProcessingState.idle,
      playing: false,
      position: Duration.zero,
    );
    idle();
    expect(released, 0);
    play(handler, playing: false);
    idle();
    idle();
    expect(released, 1);
  });

  test('buttons go to the commands', () async {
    final commands = _Commands();
    final handler = RecitationHandler()..commands = commands;
    await handler.play();
    await handler.pause();
    await handler.skipToNext();
    await handler.skipToPrevious();
    await handler.rewind();
    await handler.fastForward();
    await handler.click(MediaButton.next);
    await handler.seek(const Duration(seconds: 1));
    await handler.setSpeed(1.5);
    await handler.stop();
    expect(commands.calls, [
      'resume',
      'pause',
      'next',
      'previous',
      'skip -10',
      'skip 10',
      'next',
      'seek 0:00:01.000000',
      'speed 1.5',
      'stop',
    ]);
  });

  test('swiping a paused notification away stops', () async {
    final commands = _Commands();
    final handler = RecitationHandler()..commands = commands;
    play(handler, playing: false);
    await handler.onNotificationDeleted();
    expect(commands.calls, ['stop']);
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
