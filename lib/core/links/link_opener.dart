import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../diagnostics/app_logger.dart';
import '../l10n/l10n.dart';
import '../widgets/app_snack_bar.dart';
import '../remote_config/remote_values_provider.dart';

/// Opens an address outside the app, in the browser.
abstract interface class LinkOpener {
  /// Opens [uri]; false when nothing on the device could.
  Future<bool> open(Uri uri);
}

/// Opens addresses with the platform's browser.
class PlatformLinkOpener implements LinkOpener {
  /// Creates the opener.
  const PlatformLinkOpener();

  @override
  Future<bool> open(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// Provides the link opener. Tests override it.
final linkOpenerProvider = Provider<LinkOpener>(
  (ref) => const PlatformLinkOpener(),
);

/// Opens [uri] outside the app, and says so in a snack bar when nothing on
/// the device could.
Future<void> openLinkOrSay(BuildContext context, WidgetRef ref, Uri uri) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final failed = context.l10n.contactFailed;
  var opened = false;
  try {
    opened = await ref.read(linkOpenerProvider).open(uri);
  } on Object catch (error) {
    AppLogger.debug('Link not opened: ${error.runtimeType}');
  }
  if (!opened) messenger?.showSnackBar(AppSnackBar(failed));
}

/// The privacy policy's address: the one Remote Config sent, else
/// [AppConfig.privacyPolicy]; null while none is set. Tests override it.
final privacyPolicyProvider = Provider<Uri?>((ref) {
  final remote = ref.watch(
    remoteValuesProvider.select((values) => values.privacyPolicyUrl),
  );
  final address = remote.isNotEmpty ? remote : AppConfig.privacyPolicy;
  return address.isEmpty ? null : Uri.parse(address);
});
