import '../../../core/config/app_config.dart';
import '../../../core/maps/map_services.dart';
import '../../../core/remote_config/remote_values.dart';
import '../../../core/remote_config/remote_values_provider.dart';
import '../../startup/application/optional_startup.dart';
import '../data/consent_repository.dart';
import '../domain/consent_rules.dart';

/// Run at start-up before anything else: where consent comes first and none
/// was given, waits on [showScreen] (which ends when the person agrees, with
/// the version they read) and notes the agreement. True when the screen was shown.
///
/// Everything it asks is answered on the device. An install that cannot be
/// placed is asked, unless it has run before without being asked.
Future<bool> ensureConsent({
  required ConsentRepository consent,
  required Future<int> Function() showScreen,
  Future<AppStore> Function() store = detectAppStore,
  Future<bool> Function() googleServices = detectGoogleServices,
}) async {
  final record = await optionalStartup('consent', consent.load);
  if (record?.accepted != null) return false;
  final (from, services) = await (
    optionalStartup('store', store),
    optionalStartup('google services', googleServices),
  ).wait;
  final first = from == null || services == null
      ? record?.seen == null
      : consentComesFirst(store: from, googleServices: services);
  if (!first) {
    if (record != null && record.seen == null) {
      await optionalStartup(
        'consent',
        () => consent.saveSeen(AppConfig.privacyPolicyVersion),
      );
    }
    return false;
  }
  final version = await showScreen();
  await optionalStartup('consent', () => consent.saveAccepted(version));
  return true;
}
