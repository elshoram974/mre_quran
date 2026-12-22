import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_parser.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/ayah_texts_provider.dart';
import 'package:mre_quran/features/quran_text/application/tafsir_provider.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_texts.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/qiraa.dart';
import 'package:mre_quran/features/recitation/domain/recitation_prefs.dart';

import '../../../helpers/memory_recitation_prefs_repository.dart';

/// The ayah counts of a reading, without its words: all the clip map asks.
class _Counts implements AyahTexts {
  _Counts(this.metadata);

  @override
  final QuranMetadata metadata;

  @override
  int ayahCount(int surah) => metadata.surah(surah).ayahCount;

  @override
  bool has(AyahRef ref) => true;

  @override
  String copy(AyahRef ref) => '';

  @override
  String display(AyahRef ref) => '';

  @override
  String? mark(AyahRef ref) => null;

  @override
  int pageOf(AyahRef ref) => metadata.pageOf(ref.surah, ref.ayah);

  @override
  String get fontFamily => 'KfgqpcHafs';

  @override
  String? basmalaCopy(int surah) => null;

  @override
  String? basmalaDisplay(int surah) => null;

  @override
  List<AyahRef> ayahsOn(int page) => const [];

  @override
  bool get marksQuarters => true;
}

ProviderContainer _container(
  MushafEdition edition, {
  MemoryRecitationPrefsRepository? repository,
}) {
  final container = ProviderContainer(
    overrides: [
      printedEditionProvider.overrideWithValue(edition),
      recitationPrefsRepositoryProvider.overrideWithValue(
        repository ?? MemoryRecitationPrefsRepository(),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('the reading heard follows the Mushaf when it has reciters', () async {
    final warsh = _container(MushafEditions.warsh);
    await warsh.read(recitationPrefsProvider.future);
    expect(warsh.read(listeningQiraaProvider), Qiraa.warsh);

    final hafs = _container(MushafEditions.hafs);
    await hafs.read(recitationPrefsProvider.future);
    expect(hafs.read(listeningQiraaProvider), Qiraa.hafs);
  });

  test('every reading of the Mushaf has reciters of its own', () async {
    for (final (edition, qiraa) in [
      (MushafEditions.shubah, Qiraa.shubah),
      (MushafEditions.qalon, Qiraa.qalon),
      (MushafEditions.douri, Qiraa.douri),
    ]) {
      final container = _container(edition);
      await container.read(recitationPrefsProvider.future);
      expect(container.read(listeningQiraaProvider), qiraa);
      expect(container.read(currentReciterProvider).qiraaId, qiraa.id);
    }
  });

  test('a Mushaf reading with no reciters is heard in Hafs', () async {
    const another = MushafEdition(
      id: 'another-kfqc',
      names: {'ar': 'x'},
      manifestSha256: '',
    );
    final container = _container(another);
    await container.read(recitationPrefsProvider.future);
    expect(container.read(listeningQiraaProvider), Qiraa.hafs);
  });

  test('choosing a reading changes what is heard, never the Mushaf', () async {
    final repository = MemoryRecitationPrefsRepository();
    final container = _container(MushafEditions.hafs, repository: repository);
    await container.read(recitationPrefsProvider.future);
    await container
        .read(recitationPrefsProvider.notifier)
        .setQiraa(Qiraa.warsh);

    expect(container.read(listeningQiraaProvider), Qiraa.warsh);
    expect(container.read(printedEditionProvider), MushafEditions.hafs);
    expect(repository.prefs.qiraaOverride, 'warsh');

    await container.read(recitationPrefsProvider.notifier).setQiraa(null);
    expect(container.read(listeningQiraaProvider), Qiraa.hafs);
    expect(repository.prefs.qiraaOverride, isNull);
  });

  test('a star on a sheikh is saved, and taken off by a second tap', () async {
    final repository = MemoryRecitationPrefsRepository();
    final container = _container(MushafEditions.hafs, repository: repository);
    await container.read(recitationPrefsProvider.future);
    final notifier = container.read(recitationPrefsProvider.notifier);
    await notifier.toggleFavouriteSheikh('sudais');
    await notifier.toggleFavouriteSheikh('shuraym');
    expect(repository.prefs.favouriteSheikhs, ['sudais', 'shuraym']);
    await notifier.toggleFavouriteSheikh('sudais');
    expect(repository.prefs.favouriteSheikhs, ['shuraym']);
    expect(
      container.read(recitationPrefsProvider).requireValue.favouriteSheikhs,
      ['shuraym'],
    );
  });

  test('an unknown saved reading falls back to the Mushaf', () async {
    final container = _container(
      MushafEditions.warsh,
      repository: MemoryRecitationPrefsRepository(
        const RecitationPrefs(qiraaOverride: 'gone'),
      ),
    );
    await container.read(recitationPrefsProvider.future);
    expect(container.read(listeningQiraaProvider), Qiraa.warsh);
  });

  test('each reading remembers its own last reciter', () async {
    final repository = MemoryRecitationPrefsRepository();
    final container = _container(MushafEditions.hafs, repository: repository);
    await container.read(recitationPrefsProvider.future);
    expect(
      container.read(currentReciterProvider),
      RecitersCatalogue.defaultOf('hafs'),
    );

    final notifier = container.read(recitationPrefsProvider.notifier);
    await notifier.setReciter(RecitersCatalogue.byId('husary')!);
    await notifier.setReciter(RecitersCatalogue.byId('warsh-jazaery')!);

    expect(container.read(currentReciterProvider).id, 'husary');
    await notifier.setQiraa(Qiraa.warsh);
    expect(container.read(currentReciterProvider).id, 'warsh-jazaery');
    await notifier.setQiraa(Qiraa.hafs);
    expect(container.read(currentReciterProvider).id, 'husary');
  });

  test('a reciter that was taken out of the list is not used', () async {
    final container = _container(
      MushafEditions.hafs,
      repository: MemoryRecitationPrefsRepository(
        const RecitationPrefs(
          lastReciterByQiraa: {'hafs': 'mustafa-ismail'},
          favouriteSheikhs: ['mustafa-ismail'],
        ),
      ),
    );
    await container.read(recitationPrefsProvider.future);
    expect(
      container.read(currentReciterProvider),
      RecitersCatalogue.defaultOf('hafs'),
    );
  });

  test(
    'a saved reciter of another reading or a removed one is ignored',
    () async {
      final container = _container(
        MushafEditions.hafs,
        repository: MemoryRecitationPrefsRepository(
          const RecitationPrefs(lastReciterByQiraa: {'hafs': 'warsh-dosary'}),
        ),
      );
      await container.read(recitationPrefsProvider.future);
      expect(
        container.read(currentReciterProvider),
        RecitersCatalogue.defaultOf('hafs'),
      );
    },
  );

  test(
    'the clip map is the identity for Hafs and follows the edition map',
    () async {
      final hafs = _container(MushafEditions.hafs);
      final identity = await hafs.read(clipMapProvider.future);
      expect(identity.hafsOf(const AyahRef(2, 5)), [const AyahRef(2, 5)]);

      final counts = _Counts(
        QuranMetadataParser.parse(
          File('assets/quran/quran-data.xml').readAsStringSync(),
        ),
      );
      ProviderContainer warshWith(AyahTexts? texts) {
        final container = ProviderContainer(
          overrides: [
            printedEditionProvider.overrideWithValue(MushafEditions.warsh),
            hafsMapProvider(MushafEditions.warsh).overrideWith(
              (ref) async => {
                const AyahRef(1, 1): [const AyahRef(1, 2)],
                const AyahRef(2, 1): [const AyahRef(2, 1), const AyahRef(2, 2)],
              },
            ),
            editionTextsProvider(MushafEditions.warsh)
                .overrideWith((ref) async => texts),
          ],
        );
        addTearDown(container.dispose);
        return container;
      }

      final map = await warshWith(counts).read(clipMapProvider.future);
      expect(map.hafsOf(const AyahRef(1, 1)), [const AyahRef(1, 2)]);
      expect(map.hafsOf(const AyahRef(2, 1)), [
        const AyahRef(2, 1),
        const AyahRef(2, 2),
      ]);
      expect(map.editionOf(const AyahRef(2, 2)), const AyahRef(2, 1));

      // The ayah the map leaves out is the Hafs namesake, which the reading's
      // own ayah count shows: Hafs 1:2 is the edition's 1:1 and its 1:2.
      expect(map.editionAyahsOf(const AyahRef(1, 2)), [
        const AyahRef(1, 1),
        const AyahRef(1, 2),
      ]);
      final unknown = await warshWith(null).read(clipMapProvider.future);
      expect(unknown.editionAyahsOf(const AyahRef(1, 2)), [
        const AyahRef(1, 1),
      ]);
    },
  );
}
