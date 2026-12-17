import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/tafsir_provider.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/qiraa.dart';
import 'package:mre_quran/features/recitation/domain/recitation_prefs.dart';

import '../../../helpers/memory_recitation_prefs_repository.dart';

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

  test('a Mushaf reading with no reciters is heard in Hafs', () async {
    final qalon = _container(MushafEditions.qalon);
    await qalon.read(recitationPrefsProvider.future);
    expect(qalon.read(listeningQiraaProvider), Qiraa.hafs);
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

      final warsh = ProviderContainer(
        overrides: [
          printedEditionProvider.overrideWithValue(MushafEditions.warsh),
          hafsMapProvider(MushafEditions.warsh).overrideWith(
            (ref) async => {
              const AyahRef(1, 1): [const AyahRef(1, 2)],
              const AyahRef(2, 1): [const AyahRef(2, 1), const AyahRef(2, 2)],
            },
          ),
        ],
      );
      addTearDown(warsh.dispose);
      final map = await warsh.read(clipMapProvider.future);
      expect(map.hafsOf(const AyahRef(1, 1)), [const AyahRef(1, 2)]);
      expect(map.hafsOf(const AyahRef(2, 1)), [
        const AyahRef(2, 1),
        const AyahRef(2, 2),
      ]);
      expect(map.editionOf(const AyahRef(2, 2)), const AyahRef(2, 1));
    },
  );
}
