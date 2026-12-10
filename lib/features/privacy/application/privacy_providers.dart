import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/assets/app_assets.dart';
import '../../../core/config/app_config.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/links/link_opener.dart';
import '../../../core/remote_config/remote_values_provider.dart';
import '../data/consent_repository.dart';
import '../data/policy_repository.dart';
import '../data/policy_sources.dart';
import '../domain/privacy_policy.dart';

/// The policy's copy on the device. Tests override it.
final policyCacheProvider = Provider<PolicyCache>(
  (ref) => const FilePolicyCache(),
);

/// The hosted policy. Tests override it.
final policyFetcherProvider = Provider<PolicyFetcher>(
  (ref) => const HttpPolicyFetcher(),
);

/// Reads the policy carried in the app. Tests override it.
final bundledPolicyProvider = Provider<Future<String> Function()>(
  (ref) =>
      () => rootBundle.loadString(AppAssets.privacyPolicy),
);

/// What the device remembers of the policy. Tests override it.
final consentRepositoryProvider = Provider<ConsentRepository>(
  (ref) => LocalConsentRepository(SharedPreferencesAsync()),
);

/// The policy, kept and fetched.
final policyRepositoryProvider = Provider<PolicyRepository>(
  (ref) => PolicyRepository(
    cache: ref.watch(policyCacheProvider),
    fetcher: ref.watch(policyFetcherProvider),
    bundled: ref.watch(bundledPolicyProvider),
  ),
);

/// The policy to read: what the device has at once, then a newer one when it
/// arrives.
final privacyPolicyTextProvider = StreamProvider.autoDispose<PrivacyPolicy>(
  (ref) => ref
      .watch(policyRepositoryProvider)
      .watch(
        ref.watch(privacyPolicyProvider),
        required: ref.watch(
          remoteValuesProvider.select((values) => values.privacyPolicyVersion),
        ),
      ),
);

/// The updated policy waiting to be agreed to, or null. Set when Remote
/// Config's version is above the one agreed to (or the install started
/// with) and the text of that version has been had: never an old text called
/// new.
final pendingPolicyProvider = NotifierProvider<PendingPolicy, PrivacyPolicy?>(
  PendingPolicy.new,
);

/// Owns [pendingPolicyProvider].
class PendingPolicy extends Notifier<PrivacyPolicy?> {
  @override
  PrivacyPolicy? build() {
    final wanted = ref.watch(
      remoteValuesProvider.select((values) => values.privacyPolicyVersion),
    );
    // Nothing has arrived from Remote Config: nothing to ask.
    if (wanted > 0) unawaited(_look(wanted));
    return null;
  }

  Future<void> _look(int wanted) async {
    try {
      final record = await ref.read(consentRepositoryProvider).load();
      final known =
          record.accepted ?? record.seen ?? AppConfig.privacyPolicyVersion;
      if (!ref.mounted || wanted <= known) return;
      await for (final policy
          in ref
              .read(policyRepositoryProvider)
              .watch(ref.read(privacyPolicyProvider), required: wanted)) {
        if (!ref.mounted) return;
        if (policy.version >= wanted) state = policy;
      }
    } on Object catch (error) {
      AppLogger.debug('Policy update not checked: ${error.runtimeType}');
    }
  }

  /// Notes the agreement to the pending policy and lets the app back.
  Future<void> accept() async {
    final policy = state;
    if (policy == null) return;
    state = null;
    try {
      await ref.read(consentRepositoryProvider).saveAccepted(policy.version);
    } on Object catch (error) {
      AppLogger.debug('Agreement not saved: ${error.runtimeType}');
    }
  }
}
