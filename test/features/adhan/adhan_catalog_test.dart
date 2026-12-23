import 'dart:convert';
import 'dart:io';

import 'package:mre_quran/core/downloads/download_job.dart';
import 'package:mre_quran/core/downloads/wanted_downloads.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/adhan/data/adhan_catalog.dart';
import 'package:mre_quran/features/adhan/data/voice_store.dart';
import 'package:mre_quran/features/adhan/domain/adhan_settings.dart';
import 'package:mre_quran/features/adhan/domain/adhan_voice.dart';

import '../../helpers/fake_checked_downloads.dart';

Map<String, Object?> _voice(
  String id, {
  bool builtIn = false,
  bool fajr = false,
}) => {
  'id': id,
  if (builtIn) 'builtIn': true,
  if (fajr) 'kind': 'fajr',
  'title': {'ar': 'صوت', 'en': 'Voice'},
  'place': {'ar': 'مكان', 'en': 'Place'},
  'bytes': 10,
  'sha256': 'a' * 64,
  if (!builtIn) 'url': 'https://example.test/$id.ogg',
  'source': 'https://example.test/$id',
  'license': {'name': 'CC0', 'url': 'https://example.test/cc0'},
  'credit': 'Someone',
};

String _catalog(List<Map<String, Object?>> voices, {int schema = 2}) =>
    jsonEncode({'schema': schema, 'voices': voices});

/// The two voices every catalogue bundles: the adhan and the Fajr adhan.
List<Map<String, Object?>> get _bundled => [
  _voice('default', builtIn: true),
  _voice('default_fajr', builtIn: true, fajr: true),
];

void main() {
  final real = File('assets/adhan/voices.json').readAsStringSync();

  group('the catalogue that ships', () {
    final voices = parseAdhanCatalog(real);

    test('bundles an adhan and a Fajr adhan first, and has more of each to '
        'download', () {
      expect(voices.take(2).map((voice) => voice.id), [
        AdhanVoice.defaultId,
        AdhanVoice.defaultFajrId,
      ]);
      expect(voices.take(2).every((voice) => voice.builtIn), isTrue);
      expect(voices[1].isFajr, isTrue);
      for (final fajr in [false, true]) {
        expect(
          voices.where((voice) => !voice.builtIn && voice.isFajr == fajr),
          isNotEmpty,
        );
      }
    });

    test('every voice carries its credit, source and checksum', () {
      for (final voice in voices) {
        if (voice.license case final license?) {
          expect(license.name, isNot(contains('Permission')), reason: voice.id);
          expect(license.url, startsWith('https://'), reason: voice.id);
        }
        expect(voice.credit, isNotEmpty, reason: voice.id);
        expect(voice.sourceUrl, startsWith('https://'), reason: voice.id);
        expect(voice.sha256, matches(RegExp(r'^[0-9a-f]{64}$')));
        expect(voice.titles['ar'], isNotEmpty, reason: voice.id);
        expect(voice.titles['en'], isNotEmpty, reason: voice.id);
        if (!voice.builtIn) {
          // Each download is a file at a fixed address: a media repository
          // tag, a GitHub commit, or an archive.org item.
          expect(voice.url, startsWith('https://'), reason: voice.id);
          expect(['m4a', 'mp3', 'ogg'], contains(voice.extension));
        }
      }
    });

    test('the bundled recordings are the files the catalogue describes', () {
      for (final (id, name) in [
        (AdhanVoice.defaultId, 'adhan_default'),
        (AdhanVoice.defaultFajrId, 'adhan_fajr'),
      ]) {
        final file = File('android/app/src/main/res/raw/$name.m4a');
        final bytes = file.readAsBytesSync();
        final voice = voices.firstWhere((voice) => voice.id == id);
        expect(bytes.length, voice.bytes, reason: id);
        expect(sha256.convert(bytes).toString(), voice.sha256, reason: id);
      }
    });

    test('the dua after the adhan: one ships beside them, the other is in '
        'the catalogue to download', () {
      for (final dua in AdhanDua.values) {
        final recording = dua.recording;
        final voiceId = dua.voiceId;
        expect((recording == null) != (voiceId == null), isTrue);
        if (recording != null) {
          expect(
            File('android/app/src/main/res/raw/$recording.m4a').existsSync(),
            isTrue,
            reason: dua.name,
          );
        } else {
          final voice = voices.singleWhere((voice) => voice.id == voiceId);
          expect(voice.isDua, isTrue);
          expect(voice.builtIn, isFalse);
          expect(voice.url, startsWith('https://elshoram974.github.io/'));
          // Not in the app as well: it is downloaded.
          expect(
            File('android/app/src/main/res/raw/$voiceId.m4a').existsSync(),
            isFalse,
          );
        }
      }
      expect(AdhanDua.bundled.recording, isNotNull);
      expect(AdhanDua.parse(null), AdhanDua.bundled);
    });

    test('Sheikh Mishary\'s dua downloads from the file the media repository '
        'will serve, and passes its SHA-256', () async {
      final media = _mediaRepository();
      if (media == null) {
        markTestSkipped('the media repository is not beside this one');
        return;
      }
      // The repository's folder, served from this machine: GitHub Pages
      // serves it from the address in the catalogue once it is pushed.
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final requested = <String>[];
      server.listen((request) async {
        requested.add(request.uri.path);
        final file = File('${media.path}${request.uri.path}');
        if (!file.existsSync()) {
          request.response.statusCode = HttpStatus.notFound;
        } else {
          await request.response.addStream(file.openRead());
        }
        await request.response.close();
      });
      final published = voices.singleWhere(
        (voice) => voice.id == AdhanDua.mishary.voiceId,
      );
      expect(published.url, endsWith('/adhan/dua_after_adhan_mishary.m4a'));
      final local = AdhanVoice(
        id: published.id,
        titles: published.titles,
        places: published.places,
        bytes: published.bytes,
        sha256: published.sha256,
        sourceUrl: published.sourceUrl,
        credit: published.credit,
        kind: published.kind,
        extension: published.extension,
        // The catalogue's address, with this machine's server in its place.
        url: published.url!.replaceFirst(
          'https://elshoram974.github.io/mre_quran_global/',
          'http://127.0.0.1:${server.port}/',
        ),
      );
      final folder = Directory.systemTemp.createTempSync('mishary_dua');
      addTearDown(() => folder.deleteSync(recursive: true));
      final store = FileVoiceStore(
        downloads: FakeCheckedDownloads(
          folder,
          serve: (url) async {
            final client = HttpClient();
            try {
              final response = await (await client.getUrl(url)).close();
              return await response.expand((chunk) => chunk).toList();
            } finally {
              client.close(force: true);
            }
          },
        ),
        notice: () async =>
            (title: 't', body: 'b', errorTitle: 'e', errorBody: 'f'),
        wanted: WantedDownloads(
          job: const ChannelDownloadJob(),
          support: () async => folder,
        ),
        directory: () async => Directory('${folder.path}/adhan'),
      );
      await store.download(local);
      expect(requested, ['/adhan/dua_after_adhan_mishary.m4a']);
      final saved = await store.fileOf(local);
      expect(saved, isNotNull);
      expect(saved!.lengthSync(), local.bytes);
      expect(sha256.convert(saved.readAsBytesSync()).toString(), local.sha256);
    });

    test('every voice is written up in docs/AUDIO_SOURCES.md', () {
      final doc = File('docs/AUDIO_SOURCES.md').readAsStringSync();
      for (final voice in voices) {
        expect(doc, contains('`${voice.id}`'), reason: voice.id);
        expect(doc, contains(voice.sha256.substring(0, 8)), reason: voice.id);
      }
    });
  });

  group('parsing', () {
    test('takes a voice with no licence to name', () {
      final voice = _voice('x')..remove('license');
      final read = parseAdhanCatalog(_catalog([..._bundled, voice]));
      expect(read.last.license, isNull);
    });

    test('refuses a download that is not https', () {
      final voice = _voice('x')..['url'] = 'http://example.test/x.ogg';
      expect(
        () => parseAdhanCatalog(_catalog([..._bundled, voice])),
        throwsFormatException,
      );
    });

    test(
      'refuses a bad checksum, a repeated id, no default, an old schema',
      () {
        final bad = _voice('x')..['sha256'] = 'abc';
        expect(
          () => parseAdhanCatalog(_catalog([..._bundled, bad])),
          throwsFormatException,
        );
        expect(
          () => parseAdhanCatalog(_catalog([..._bundled, _voice('default')])),
          throwsFormatException,
        );
        expect(
          () => parseAdhanCatalog(_catalog([_voice('x')])),
          throwsFormatException,
        );
        expect(
          () => parseAdhanCatalog(_catalog(_bundled, schema: 1)),
          throwsFormatException,
        );
        // No bundled Fajr adhan, or one that is not for Fajr.
        expect(
          () => parseAdhanCatalog(_catalog([_voice('default', builtIn: true)])),
          throwsFormatException,
        );
        expect(
          () => parseAdhanCatalog(
            _catalog([
              _voice('default', builtIn: true),
              _voice('default_fajr', builtIn: true),
            ]),
          ),
          throwsFormatException,
        );
      },
    );

    test('puts the bundled voice first whatever the order', () {
      final voices = parseAdhanCatalog(_catalog([_voice('x'), ..._bundled]));
      expect(voices.map((voice) => voice.id), ['default', 'default_fajr', 'x']);
    });

    test('names fall back to Arabic', () {
      final voice = parseAdhanCatalog(_catalog(_bundled)).first;
      expect(voice.title('en'), 'Voice');
      expect(voice.title('fr'), 'صوت');
      expect(voice.place('fr'), 'مكان');
    });
  });
}

/// The media repository's folder: `mre_quran_global`, beside this repository
/// (or beside the checkout this one is a worktree of). Null where there is
/// none, as in CI, or where Mishary's dua is not in it yet.
Directory? _mediaRepository() {
  for (var folder = Directory.current.absolute; ; folder = folder.parent) {
    final media = Directory('${folder.path}/mre_quran_global');
    if (File('${media.path}/adhan/dua_after_adhan_mishary.m4a').existsSync()) {
      return media;
    }
    if (folder.parent.path == folder.path) return null;
  }
}
