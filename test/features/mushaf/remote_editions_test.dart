import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/remote_config/remote_values.dart';
import 'package:mre_quran/core/remote_config/remote_values_provider.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';

import '../../helpers/memory_settings_repository.dart';

class _Source implements RemoteConfigSource {
  _Source(this.values);

  final RemoteValues values;

  @override
  Future<void> start(void Function(RemoteValues values) onValues) async =>
      onValues(values);
}

ProviderContainer _container(Map<String, String> remote) {
  final container = ProviderContainer(
    overrides: [
      remoteConfigSourceProvider.overrideWithValue(
        _Source(RemoteValues.read((key) => remote[key] ?? '')),
      ),
      settingsRepositoryProvider.overrideWithValue(
        MemorySettingsRepository()
          ..settings = const AppSettings(mushafEdition: MushafEditions.warsh),
      ),
    ],
  );
  addTearDown(container.dispose);
  container.listen(remoteValuesProvider, (_, _) {});
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('an edition hidden from afar is not offered, and whoever chose it '
      'reads Hafs until it comes back; Hafs is never hidden', () async {
    final hidden = _container({
      RemoteValues.disabledEditionsKey: '["warsh-kfqc", "hafs-kfqc"]',
    });
    await hidden.read(settingsProvider.future);
    await pumpEventQueue();
    expect(
      hidden.read(availableEditionsProvider),
      isNot(contains(MushafEditions.warsh)),
    );
    expect(
      hidden.read(availableEditionsProvider),
      contains(MushafEditions.hafs),
    );
    expect(hidden.read(printedEditionProvider), MushafEditions.hafs);
    // The choice is kept.
    expect(
      hidden.read(settingsProvider).value!.mushafEdition,
      MushafEditions.warsh,
    );

    final shown = _container({});
    await shown.read(settingsProvider.future);
    await pumpEventQueue();
    expect(shown.read(printedEditionProvider), MushafEditions.warsh);
  });

  test('a host named for an edition serves its pages and archives; the '
      'checksums stay the bundled ones', () async {
    final bundled = await _container({})
        .read(svgManifestProvider(MushafEditions.hafs).future);
    final moved = _container({
      RemoteValues.mediaHostsKey: jsonEncode({
        'hafs-kfqc': {
          'base': 'https://mirror.example/hafs/kfqc',
          'archives': 'https://mirror.example/packs/',
        },
      }),
    });
    await pumpEventQueue();
    final manifest = await moved.read(
      svgManifestProvider(MushafEditions.hafs).future,
    );
    expect(
      manifest.url(1, 'svg'),
      Uri.parse('https://mirror.example/hafs/kfqc/svg/001.svg'),
    );
    expect(
      manifest.archives.first.url,
      Uri.parse('https://mirror.example/packs/${bundled.archives.first.name}'),
    );
    expect(manifest.archives.first.sha256, bundled.archives.first.sha256);
    expect(manifest.pages, bundled.pages);
  });
}
