import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../remote_config/remote_values_provider.dart';
import 'app_feature.dart';
import 'feature_store.dart';

/// Keeps the restriction on the device. Tests override it.
final featureStoreProvider = Provider<FeatureStore>(
  (ref) => const FeatureStore(),
);

/// The restriction kept from an earlier run, which `main` reads before the
/// first screen.
final initialFeaturesProvider = Provider<Features>((ref) => Features.all);

/// The features that are on: what Remote Config last said, everything until
/// it has said anything.
final featuresProvider = NotifierProvider<FeaturesNotifier, Features>(
  FeaturesNotifier.new,
);

/// Owns [featuresProvider].
class FeaturesNotifier extends Notifier<Features> {
  @override
  Features build() {
    final sent = ref.watch(
      remoteValuesProvider.select(
        (values) => values.received ? values.features : null,
      ),
    );
    if (sent == null) return ref.watch(initialFeaturesProvider);
    unawaited(ref.read(featureStoreProvider).save(sent));
    return sent;
  }
}
