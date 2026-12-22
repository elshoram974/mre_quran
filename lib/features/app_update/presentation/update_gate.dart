import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/config/store_links.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/links/link_opener.dart';
import '../../../core/remote_config/remote_values.dart';
import '../../../core/remote_config/remote_values_provider.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_brand.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../privacy/application/privacy_providers.dart';
import '../../startup/application/startup_providers.dart';

/// Asks for the update the store's rule in Remote Config asks for
/// (`app_update_config`, `docs/REMOTE_CONFIG_PLAN.md`):
///
/// - below the lowest build allowed, a screen over the whole app with the
///   way to the store, which nothing else can be reached past. Meant for a
///   strong reason only, such as a fault in the Quran's text;
/// - below the newest build, when the rule offers it, a sheet once a session
///   that the person may put off.
///
/// Until the rules arrive, and with none, nothing is asked: the app works
/// offline and never waits for them.
class UpdateGate extends ConsumerStatefulWidget {
  /// Creates the gate over [child].
  const UpdateGate({required this.child, super.key});

  /// The app.
  final Widget child;

  @override
  ConsumerState<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends ConsumerState<UpdateGate> {
  bool _offered = false;
  Timer? _retry;

  @override
  void dispose() {
    _retry?.cancel();
    super.dispose();
  }

  /// Offers the update once a session, when the app is up and nothing is
  /// open over the first screen.
  Future<void> _offer() async {
    if (_offered || !mounted) return;
    final navigator = ref
        .read(routerProvider)
        .routerDelegate
        .navigatorKey
        .currentState;
    if (!ref.read(startupReadyProvider) ||
        ref.read(pendingPolicyProvider) != null ||
        navigator == null ||
        navigator.canPop()) {
      _retry?.cancel();
      _retry = Timer(const Duration(seconds: 5), () => unawaited(_offer()));
      return;
    }
    // Without the store's address the button would do nothing.
    final store = ref.read(appStoreProvider).value;
    if (store == null || ref.read(storeUrlProvider(store)).isEmpty) {
      return;
    }
    _offered = true;
    final context = navigator.context;
    final l10n = context.l10n;
    final update = await AppConfirmSheet.show(
      context: context,
      title: l10n.updateAvailableTitle,
      message: l10n.updateAvailableBody,
      confirmLabel: l10n.updateNow,
      cancelLabel: l10n.updateLater,
      icon: Icons.system_update_rounded,
    );
    if (update && mounted) await openStore(ref);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(updateNeedProvider, (_, need) {
      if (need == UpdateNeed.optional) unawaited(_offer());
    });
    final required = ref.watch(updateNeedProvider) == UpdateNeed.required;
    if (!required) return widget.child;
    return Stack(
      children: [
        ExcludeSemantics(child: widget.child),
        const Positioned.fill(child: _UpdateRequired()),
      ],
    );
  }
}

/// Opens the app's page in the store this install came from; nothing when
/// its address is not known yet.
Future<void> openStore(WidgetRef ref) async {
  try {
    final store = await ref.read(appStoreProvider.future);
    final url = ref.read(storeUrlProvider(store));
    if (url.isEmpty) return;
    await ref.read(linkOpenerProvider).open(Uri.parse(url));
  } on Object catch (error) {
    AppLogger.debug('Store not opened: ${error.runtimeType}');
  }
}

class _UpdateRequired extends ConsumerWidget {
  const _UpdateRequired();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Whether there is somewhere to send them; else they are told how.
    final store = ref.watch(appStoreProvider).value;
    final linked =
        store != null && ref.watch(storeUrlProvider(store)).isNotEmpty;
    return Material(
      color: scheme.surface,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTokens.readingMaxWidth,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.all(AppTokens.spaceLarge),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppIcon(size: AppTokens.appIconHero),
                  const SizedBox(height: AppTokens.spaceSmall),
                  const AppBrand(withIcon: false),
                  const SizedBox(height: AppTokens.spaceMedium),
                  Text(
                    l10n.updateRequiredTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppTokens.spaceSmall),
                  Text(
                    linked
                        ? l10n.updateRequiredBody
                        : l10n.updateRequiredByHand(l10n.appTitle),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (linked) ...[
                    const SizedBox(height: AppTokens.spaceLarge),
                    FilledButton.icon(
                      onPressed: () => openStore(ref),
                      icon: const Icon(Icons.open_in_new),
                      label: Text(l10n.updateNow),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
