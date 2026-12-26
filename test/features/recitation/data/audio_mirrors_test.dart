import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/data/audio_downloader.dart';
import 'package:mre_quran/features/recitation/data/audio_host_health.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';
import 'package:mre_quran/features/recitation/data/ayah_clip_url.dart';
import 'package:mre_quran/features/recitation/data/fallback_ayah_audio_fetcher.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';

import '../../../helpers/per_ayah_reciters.dart';

/// Answers each host as [hosts] says: a failure to throw, a response, or by
/// default a whole recording.
class _Hosts implements AyahAudioFetcher {
  final Map<String, Object> hosts = {};
  final List<String> asked = [];

  @override
  Future<AyahAudioResponse> open(Uri url, {AyahAudioToken? token}) async {
    asked.add(url.host);
    final answer = hosts[url.host];
    if (answer is AyahAudioException) throw answer;
    if (answer is AyahAudioFailure) throw AyahAudioException(answer);
    if (answer is Future<AyahAudioResponse>) return answer;
    return answer as AyahAudioResponse? ?? _audio();
  }
}

AyahAudioResponse _audio({String type = 'audio/mpeg', int length = 4096}) =>
    AyahAudioResponse(
      contentType: type,
      contentLength: length,
      body: const Stream.empty(),
    );

const String _primary = 'everyayah.com';
const String _islamic = 'cdn.islamic.network';
const String _quranicAudio = 'mirrors.quranicaudio.com';

void main() {
  usePerAyahReciters();
  final url = Uri.parse(
    'https://everyayah.com/data/Alafasy_128kbps/002255.mp3',
  );
  late _Hosts hosts;
  late DateTime now;
  late AudioHostHealth health;
  late FallbackAyahAudioFetcher fetcher;
  late bool on;
  late bool online;

  setUp(() {
    hosts = _Hosts();
    now = DateTime(2026);
    health = AudioHostHealth(clock: () => now);
    on = true;
    online = true;
    fetcher = FallbackAyahAudioFetcher(
      hosts,
      health,
      mirrorsOn: () => on,
      online: () async => online,
      attemptTimeout: const Duration(milliseconds: 50),
    );
  });

  Matcher throwsFailure(AyahAudioFailure failure) => throwsA(
    isA<AyahAudioException>().having((e) => e.failure, 'failure', failure),
  );

  test('mirrors are the same reciter, numbered as each host counts', () {
    expect(clipUriCandidates(url).map((u) => '$u'), [
      '$url',
      'https://cdn.islamic.network/quran/audio/128/ar.alafasy/262.mp3',
      'https://mirrors.quranicaudio.com/everyayah/Alafasy_128kbps/002255.mp3',
    ]);
  });

  test('a mirror gives Al-Fatiha 1 for a basmala file', () {
    final basmala = basmalaClipUri(RecitersCatalogue.byId('alafasy')!);
    expect(clipUriCandidates(basmala).skip(1).map((u) => u.pathSegments.last), [
      '1.mp3',
      '001001.mp3',
    ]);
  });

  test('a reciter without a mirror, and an unknown address, stay alone', () {
    for (final id in [
      'muaiqly',
      'budair',
      'minshawi-teacher',
      'warsh-dosary',
      'warsh-jazaery',
      'ajmi',
      'fares-abbad',
      'qatami',
      'matroud',
      'ali-jaber',
      'jibreel',
      'bukhatir',
      'basfar',
    ]) {
      expect(RecitersCatalogue.byId(id)!.mirrors, isEmpty, reason: id);
    }
    expect(
      RecitersCatalogue.all.where(
        (r) => r.mirrors.isEmpty && !r.isSurahRecording,
      ),
      hasLength(13),
    );
    // A surah recording is mp3quran.net's own and has no mirror: its address
    // is never taken for one of EveryAyah's.
    for (final r in RecitersCatalogue.all.where((r) => r.isSurahRecording)) {
      expect(r.mirrors, isEmpty, reason: r.id);
      final own = surahRecordingUri(r, 2);
      expect(clipUriCandidates(own), [own], reason: r.id);
    }
    final other = Uri.parse('https://example.test/001001.mp3');
    expect(clipUriCandidates(other), [other]);
  });

  test('ayah numbers agree with the Quran metadata', () {
    final xml = File('assets/quran/quran-data.xml').readAsStringSync();
    final rows = RegExp(r'<sura index="(\d+)" ayas="(\d+)" start="(\d+)"')
        .allMatches(xml)
        .toList();
    expect(rows, hasLength(114));
    for (final row in rows) {
      final surah = int.parse(row[1]!);
      expect(ayahNumberInMushaf(surah, 1), int.parse(row[3]!) + 1);
    }
    expect(ayahNumberInMushaf(114, 6), 6236);
  });

  Future<void> refused() =>
      expectLater(fetcher.open(url), throwsA(isA<AyahAudioException>()));

  test('with the switch off only everyayah.com is ever asked', () async {
    on = false;
    for (final answer in [
      const AyahAudioException(AyahAudioFailure.notFound, status: 404),
      const AyahAudioException(AyahAudioFailure.network, status: 500),
      const AyahAudioException(AyahAudioFailure.network),
    ]) {
      hosts.hosts[_primary] = answer;
      await refused();
    }
    expect(hosts.asked, [_primary, _primary, _primary]);
  });

  for (final (name, failure) in const [
    ('404', AyahAudioException(AyahAudioFailure.notFound, status: 404)),
    ('500', AyahAudioException(AyahAudioFailure.network, status: 500)),
    ('503', AyahAudioException(AyahAudioFailure.busy, status: 503)),
    ('unreachable', AyahAudioException(AyahAudioFailure.network)),
  ]) {
    test('$name goes on to the next mirror', () async {
      hosts.hosts[_primary] = failure;
      await fetcher.open(url);
      expect(hosts.asked, [_primary, _islamic]);
    });
  }

  test('429, 403, a page and being offline stay with everyayah.com', () async {
    for (final answer in <Object>[
      const AyahAudioException(AyahAudioFailure.busy, status: 429),
      const AyahAudioException(AyahAudioFailure.network, status: 403),
      _audio(type: 'text/html'),
      _audio(length: 20),
    ]) {
      hosts.hosts[_primary] = answer;
      await refused();
    }
    online = false;
    hosts.hosts[_primary] = const AyahAudioException(AyahAudioFailure.network);
    await refused();
    expect(hosts.asked, List.filled(5, _primary));
  });

  test('everyayah.com is asked each time, and turning off holds', () async {
    hosts.hosts[_primary] = AyahAudioFailure.network;
    await fetcher.open(url);
    await fetcher.open(url);
    expect(hosts.asked, [_primary, _islamic, _primary, _islamic]);
    on = false;
    hosts.asked.clear();
    await refused();
    expect(hosts.asked, [_primary]);
  });

  test('a mirror that failed is asked after the other for a while', () async {
    hosts.hosts[_primary] = AyahAudioFailure.network;
    hosts.hosts[_islamic] = _audio(type: 'text/html');
    await fetcher.open(url);
    expect(hosts.asked, [_primary, _islamic, _quranicAudio]);
    hosts.asked.clear();
    await fetcher.open(url);
    expect(hosts.asked, [_primary, _quranicAudio]);
    now = now.add(AudioHostHealth.restFor);
    hosts
      ..asked.clear()
      ..hosts.remove(_islamic);
    await fetcher.open(url);
    expect(hosts.asked, [_primary, _islamic]);
  });

  test('a host that does not answer is left for the next', () async {
    hosts.hosts[_primary] = Completer<AyahAudioResponse>().future;
    await fetcher.open(url);
    expect(hosts.asked, [_primary, _islamic]);
  });

  test('notFound is only reported when every host said so', () async {
    const missing = AyahAudioException(AyahAudioFailure.notFound, status: 404);
    hosts.hosts[_primary] = missing;
    hosts.hosts[_islamic] = missing;
    hosts.hosts[_quranicAudio] = AyahAudioFailure.network;
    await expectLater(
      fetcher.open(url),
      throwsFailure(AyahAudioFailure.network),
    );
    hosts.hosts[_quranicAudio] = missing;
    health = AudioHostHealth();
    fetcher = FallbackAyahAudioFetcher(
      hosts,
      health,
      mirrorsOn: () => on,
      online: () async => online,
    );
    await expectLater(
      fetcher.open(url),
      throwsFailure(AyahAudioFailure.notFound),
    );
  });

  test('a cancelled request asks no further', () async {
    final token = AyahAudioToken()..cancel();
    await expectLater(
      fetcher.open(url, token: token),
      throwsFailure(AyahAudioFailure.cancelled),
    );
    expect(hosts.asked, isEmpty);
  });

  test('a download blames the host for 404, 5xx or no way to reach it', () {
    bool blames(
      TaskStatus status,
      TaskException? exception, {
      bool online = true,
    }) => BackgroundAudioDownloader.isHostFailure(
      status,
      exception,
      online: online,
    );

    expect(blames(TaskStatus.notFound, null), isTrue);
    expect(blames(TaskStatus.failed, TaskHttpException('', 502)), isTrue);
    expect(blames(TaskStatus.failed, TaskHttpException('', 429)), isFalse);
    expect(blames(TaskStatus.failed, TaskConnectionException('')), isTrue);
    expect(
      blames(TaskStatus.failed, TaskConnectionException(''), online: false),
      isFalse,
    );
    expect(blames(TaskStatus.failed, TaskFileSystemException('')), isFalse);
  });
}
