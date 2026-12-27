import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/domain/download_groups.dart';

import '../../../helpers/fake_quran_metadata_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a download is of surahs, a juz or ayahs', () async {
    final metadata = await FakeQuranMetadataSource().load();
    DownloadKind of(AyahRef from, AyahRef to) =>
        downloadKind(metadata, (from: from, to: to));
    expect(
      of(const AyahRef(112, 1), const AyahRef(112, 4)),
      DownloadKind.surahs,
    );
    expect(
      of(const AyahRef(112, 1), const AyahRef(114, 6)),
      DownloadKind.surahs,
    );
    expect(
      of(const AyahRef(112, 1), const AyahRef(112, 3)),
      DownloadKind.ayahs,
    );
    expect(
      of(const AyahRef(112, 2), const AyahRef(112, 4)),
      DownloadKind.ayahs,
    );
    expect(of(const AyahRef(1, 1), const AyahRef(114, 6)), DownloadKind.juz);
    final last = juzSpan(metadata, metadata.juzs.length);
    expect(downloadKind(metadata, last), DownloadKind.juz);
  });
}
