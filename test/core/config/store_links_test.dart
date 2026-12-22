import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/config/app_config.dart';
import 'package:mre_quran/core/config/store_links.dart';
import 'package:mre_quran/core/remote_config/remote_values.dart';
import 'package:mre_quran/core/remote_config/remote_values_provider.dart';

import '../../helpers/rating_app.dart';

void main() {
  test('only a store that has the app is a link', () {
    final links = StoreLink.available(const [
      (store: 'Google Play', url: 'https://play.google.com/store/apps/x'),
      (store: 'App Store', url: ''),
      (store: 'AppGallery', url: '  https://appgallery.huawei.com/app/x  '),
    ]);
    expect(links, const [
      StoreLink('Google Play', 'https://play.google.com/store/apps/x'),
      StoreLink('AppGallery', 'https://appgallery.huawei.com/app/x'),
    ]);
  });

  test('an address that is not a web address is left out too', () {
    final links = StoreLink.available(const [
      (store: 'A', url: 'play.google.com/x'),
      (store: 'B', url: 'ftp://example.test/x'),
      (store: 'C', url: 'not a link'),
      (store: 'D', url: 'https://'),
      (store: 'E', url: 'http://example.test/x'),
    ]);
    expect(links.map((link) => link.store), ['E']);
  });

  test('the order of the stores is the order they are written in', () {
    final links = StoreLink.available(const [
      (store: 'Second', url: 'https://b.test/'),
      (store: 'First', url: 'https://a.test/'),
    ]);
    expect(links.map((link) => link.store), ['Second', 'First']);
  });

  Future<List<String>> shared(AppStore store) async {
    final container = ProviderContainer(
      overrides: [
        remoteConfigSourceProvider.overrideWithValue(
          const FakeRemote(RemoteValues()),
        ),
        appStoreProvider.overrideWith((ref) async => store),
      ],
    );
    addTearDown(container.dispose);
    await container.read(appStoreProvider.future);
    return [for (final link in container.read(storeLinksProvider)) link.store];
  }

  test('an Apple install shares the App Store alone (2.3.10)', () async {
    expect(await shared(AppStore.apple), ['App Store']);
  });

  test('a Google or Huawei install shares all the stores', () async {
    for (final store in [AppStore.google, AppStore.huawei]) {
      expect(await shared(store), ['Google Play', 'App Store', 'AppGallery']);
    }
  });

  test('the config names the three stores, whatever their addresses', () {
    expect(AppConfig.stores.map((entry) => entry.store), [
      'Google Play',
      'App Store',
      'AppGallery',
    ]);
  });
}
