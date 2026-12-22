import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/store_links.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/links/link_opener.dart';
import '../../../core/remote_config/remote_values.dart';
import '../../../core/remote_config/remote_values_provider.dart';

/// The addresses to try, in order, to leave a rating in [store], given the
/// address of the app's page there ([page], from `storeUrlProvider`).
///
/// Google Play opens its own app at the page with `market://details?id=` when
/// the page's address names the package, the page itself after it. The App
/// Store's page opens the review sheet with `action=write-review` added to its
/// query. AppGallery's address opens in AppGallery on a Huawei phone and in
/// the browser elsewhere. Empty when there is no page.
List<Uri> ratingUris(AppStore store, String page) {
  final address = Uri.tryParse(page.trim());
  if (address == null || address.host.isEmpty) return const [];
  return switch (store) {
    AppStore.google => [
      if (address.queryParameters['id'] case final id? when id.isNotEmpty)
        Uri(scheme: 'market', host: 'details', queryParameters: {'id': id}),
      address,
    ],
    AppStore.apple => [
      address.replace(
        queryParameters: {...address.queryParameters, 'action': 'write-review'},
      ),
    ],
    AppStore.huawei => [address],
  };
}

/// Opens the rating page of the store this install came from. False when
/// the store has no address or nothing on the phone opened one.
final ratingOpenerProvider = Provider<Future<bool> Function()>(
  (ref) => () async {
    final store = await ref.read(appStoreProvider.future);
    final page = ref.read(storeUrlProvider(store));
    final opener = ref.read(linkOpenerProvider);
    for (final uri in ratingUris(store, page)) {
      try {
        if (await opener.open(uri)) return true;
      } on Object catch (error) {
        AppLogger.debug('Rating page not opened: ${error.runtimeType}');
      }
    }
    return false;
  },
);

/// Whether the store this install came from has a page to rate in: the
/// settings row and the card are shown only then.
final canRateProvider = Provider<bool>((ref) {
  final store = ref.watch(appStoreProvider).value;
  return store != null &&
      ratingUris(store, ref.watch(storeUrlProvider(store))).isNotEmpty;
});
