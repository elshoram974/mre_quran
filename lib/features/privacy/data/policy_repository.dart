import '../../../core/diagnostics/app_logger.dart';
import '../domain/privacy_policy.dart';
import 'policy_sources.dart';

/// The policy, from the device whenever it can be: the page is fetched the
/// first time, and again only when a newer version than the one held is
/// wanted. The bundled copy stands in until then, so there is always a text
/// to read and agree to.
class PolicyRepository {
  /// Creates the repository.
  const PolicyRepository({
    required this.cache,
    required this.fetcher,
    required this.bundled,
  });

  /// The copy kept on the device.
  final PolicyCache cache;

  /// The hosted page.
  final PolicyFetcher fetcher;

  /// Reads the page carried in the app.
  final Future<String> Function() bundled;

  /// The newest policy for [required]: first what the device has, then, when
  /// nothing was ever fetched or what it has is older than [required], what
  /// [address] serves, if that is no older. A copy newer than [required] and
  /// than the bundled one may be a version published and taken back, so it is
  /// asked for again.
  Stream<PrivacyPolicy> watch(Uri? address, {required int required}) async* {
    final kept = await _kept();
    final carried = PrivacyPolicy.parse(await bundled())!;
    final local = kept != null && kept.version >= carried.version
        ? kept
        : carried;
    yield local;
    final withdrawn =
        kept != null && required >= carried.version && kept.version > required;
    final held = kept != null && local.version >= required && !withdrawn;
    if (address == null || held) return;
    final oldest = withdrawn ? carried.version : local.version;
    try {
      final fetched = PrivacyPolicy.parse(await fetcher.fetch(address));
      if (fetched == null || fetched.version < oldest) return;
      // Kept before it is handed on: a listener may stop there.
      await _keep(fetched);
      yield fetched;
    } on Object catch (error) {
      AppLogger.debug('Policy not fetched: ${error.runtimeType}');
    }
  }

  Future<void> _keep(PrivacyPolicy policy) async {
    try {
      await cache.write(policy.source);
    } on Object catch (error) {
      AppLogger.debug('Policy not kept: ${error.runtimeType}');
    }
  }

  Future<PrivacyPolicy?> _kept() async {
    try {
      final page = await cache.read();
      return page == null ? null : PrivacyPolicy.parse(page);
    } on Object catch (error) {
      AppLogger.debug('Policy not read: ${error.runtimeType}');
      return null;
    }
  }
}
