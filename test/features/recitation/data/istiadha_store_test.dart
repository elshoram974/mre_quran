import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';
import 'package:mre_quran/features/recitation/data/istiadha_clips.dart';
import 'package:mre_quran/features/recitation/data/istiadha_store.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/reciter.dart';

/// Answers every address with [bytes], or fails when offline.
class _Host implements AyahAudioFetcher {
  List<int>? bytes;
  final List<String> opened = <String>[];

  @override
  Future<AyahAudioResponse> open(Uri url, {AyahAudioToken? token}) async {
    opened.add(url.toString());
    final body = bytes;
    if (body == null) {
      throw const AyahAudioException(AyahAudioFailure.network);
    }
    return AyahAudioResponse(
      contentLength: body.length,
      body: Stream.value(body),
    );
  }
}

Reciter _reciter(String sheikhId) =>
    RecitersCatalogue.all.firstWhere((r) => r.sheikhId == sheikhId);

void main() {
  late Directory folder;
  late _Host host;
  late IstiadhaStore store;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('istiadha');
    host = _Host();
    store = IstiadhaStore(fetcher: host, directory: () async => folder);
  });
  tearDown(() => folder.deleteSync(recursive: true));

  test('a sheikh with one says it, another hears Al-Husary', () {
    expect(IstiadhaClips.of(_reciter('alafasy')).folder, 'Alafasy_128kbps');
    expect(IstiadhaClips.of(_reciter('warsh-husary')).folder, 'Husary_128kbps');
    // EveryAyah's file under this name is another man's voice.
    expect(IstiadhaClips.of(_reciter('ghamdi')).folder, 'Husary_128kbps');
    expect(
      IstiadhaClips.of(_reciter('shatri')).uri.toString(),
      'https://everyayah.com/data/Abu_Bakr_Ash-Shaatree_128kbps/'
      'audhubillah.mp3',
    );
  });

  test('without a connection a silence stands in', () async {
    final path = await store.fileFor(_reciter('husary'));
    expect(path, endsWith('silence.wav'));
    final wav = File(path!).readAsBytesSync();
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(wav, hasLength(44 + 24000), reason: '1.5 s at 8 kHz, 16 bits');
  });

  test('a file that is not the listed one is not played', () async {
    host.bytes = List<int>.filled(2000, 7);
    expect(
      sha256.convert(host.bytes!).toString(),
      isNot(IstiadhaClips.of(_reciter('husary')).sha256),
    );
    expect(await store.fileFor(_reciter('husary')), endsWith('silence.wav'));
    expect(folder.listSync().where((f) => f.path.endsWith('.mp3')), isEmpty);
  });

  test('a saved one plays without asking again', () async {
    final file = File('${folder.path}/Husary_128kbps.mp3')
      ..writeAsBytesSync([1, 2, 3]);
    expect(await store.fileFor(_reciter('husary')), file.path);
    await store.prefetch([_reciter('husary'), _reciter('ghamdi')]);
    expect(host.opened, isEmpty);
  });
}
