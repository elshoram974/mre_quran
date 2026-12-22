import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../remote_config/remote_values.dart';
import '../remote_config/remote_values_provider.dart';
import 'app_config.dart';

/// The app's page in one store, to put in what is shared.
@immutable
class StoreLink {
  /// Creates the link of [store] at [url].
  const StoreLink(this.store, this.url);

  /// The store's name: "Google Play".
  final String store;

  /// The address of the app's page there.
  final String url;

  /// The links worth sharing among [stores], in their order: those with an
  /// address that is a real web address. An empty or malformed one is left
  /// out, as if the app were not in that store yet.
  static List<StoreLink> available(
    Iterable<({String store, String url})> stores,
  ) => [
    for (final (:store, :url) in stores)
      if (_isWebAddress(url.trim())) StoreLink(store, url.trim()),
  ];

  static bool _isWebAddress(String address) {
    final uri = Uri.tryParse(address);
    return uri != null &&
        uri.host.isNotEmpty &&
        (uri.scheme == 'https' || uri.scheme == 'http');
  }

  @override
  bool operator ==(Object other) =>
      other is StoreLink && other.store == store && other.url == url;

  @override
  int get hashCode => Object.hash(store, url);
}

/// The app's page in [store]: the address Remote Config sent ([values]),
/// else [AppConfig]'s, which is empty until the app is in that store.
String storeUrlOf(AppStore store, RemoteValues values) =>
    values.storeLinks[store] ??
    switch (store) {
      AppStore.google => AppConfig.googlePlayUrl,
      AppStore.apple => AppConfig.appStoreUrl,
      AppStore.huawei => AppConfig.appGalleryUrl,
    };

/// [storeUrlOf] with the values Remote Config sent. Tests override it.
final storeUrlProvider = Provider.family<String, AppStore>(
  (ref, store) => storeUrlOf(store, ref.watch(remoteValuesProvider)),
);

/// The stores the app can be shared with, in [AppConfig.stores]'s order,
/// with the addresses Remote Config sent over the app's own. An install from
/// the App Store names that one alone: Apple rejects an app that names other
/// stores (guideline 2.3.10). Tests override it.
final storeLinksProvider = Provider<List<StoreLink>>((ref) {
  final values = ref.watch(remoteValuesProvider);
  final apple = ref.watch(appStoreProvider).value == AppStore.apple;
  const stores = [AppStore.google, AppStore.apple, AppStore.huawei];
  return StoreLink.available([
    for (final (index, (:store, url: _)) in AppConfig.stores.indexed)
      if (!apple || stores[index] == AppStore.apple)
        (store: store, url: storeUrlOf(stores[index], values)),
  ]);
});
