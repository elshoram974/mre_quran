import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/features/app_feature.dart';
import '../core/features/features_provider.dart';
import '../core/input/app_keys.dart';
import '../core/l10n/l10n.dart';
import '../core/layout/adaptive_layout.dart';
import '../core/theme/app_platform.dart';
import '../core/theme/app_tokens.dart';
import '../core/widgets/app_bar_action.dart';
import '../core/widgets/app_confirm_sheet.dart';
import '../core/widgets/app_snack_bar.dart';
import '../core/widgets/keep_screen_awake.dart';
import '../features/mushaf/application/mushaf_packs.dart';
import '../features/mushaf/application/reader_immersive_provider.dart';
import '../features/mushaf/presentation/offline_packs_section.dart';
import '../features/mushaf/presentation/reader_navigation.dart';
import '../features/prayer/application/prayer_provider.dart';
import '../features/recitation/presentation/listen_head_card.dart';
import '../features/startup/application/startup_providers.dart';
import 'router.dart';
import 'shell/glass_shell.dart';
import 'shell/material_shell.dart';
import 'shell/mini_player_layer.dart';
import 'shell/shell_destination.dart';
import '../features/recitation/presentation/keep_heard.dart';

/// The number keys, for the tabs in their order.
const List<PhysicalKeyboardKey> _digits = [
  PhysicalKeyboardKey.digit1,
  PhysicalKeyboardKey.digit2,
  PhysicalKeyboardKey.digit3,
  PhysicalKeyboardKey.digit4,
  PhysicalKeyboardKey.digit5,
  PhysicalKeyboardKey.digit6,
];

/// Top-level scaffold. Picks native chrome for the current platform.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A download that stopped is said wherever the person is.
    ref.listen(packFailureProvider, (_, failure) {
      if (failure != null) _sayPackStopped(context, failure);
    });
    return _layout(ref);
  }

  Widget _layout(WidgetRef ref) => LayoutBuilder(
    builder: (context, constraints) {
      final bottomBar = ShellNavigation.bottomBarIn(constraints.biggest);
      final features = ref.watch(featuresProvider);
      // The tabs that have something to offer, by their branch.
      final shownTabs = [
        for (var i = 0; i < AppRoute.tabs.length; i++)
          if (isTabAllowed(features, AppRoute.tabs[i])) i,
      ];
      final all = ShellDestination.of(context);
      final destinations = [for (final i in shownTabs) all[i]];
      final tab = AppRoute.tabs[navigationShell.currentIndex];
      final at = shownTabs.indexOf(navigationShell.currentIndex);
      final index = at < 0 ? 0 : at;
      final reader = tab == AppRoute.reader;
      final immersive = reader && ref.watch(readerImmersiveProvider);
      // The prayer times tab is drawn inert until its choices and place are
      // read; the shell's bar says it is loading meanwhile.
      final loading =
          tab == AppRoute.prayerTimes &&
          ref.watch(prayerProvider.select((s) => !s.hasValue && !s.hasError));
      // The Mushaf shows its own player; the others carry the mini player
      // above the navigation, Listen once its own card is scrolled away.
      final listenCard =
          tab == AppRoute.listen && !ref.watch(listenHeadHiddenProvider);
      final theme = Theme.of(context);
      // What Listen keeps on the phone is reached from its bar, wherever the
      // page is scrolled.
      final actions = <Widget>[
        if (tab == AppRoute.listen) const KeepHeardAction(),
        if (tab == AppRoute.listen)
          AppBarAction(
            key: const ValueKey('listenStorageLink'),
            icon: Icons.storage_outlined,
            label: context.l10n.recStorageLink,
            onPressed: () => context.push(AppRoute.recitationStorage.path),
          ),
      ];

      Widget chrome(ValueChanged<double> onRoom) {
        // The tabs keep the app's own theme: only the Scaffolds around them
        // see the lifted snack bars, so no tab is rebuilt with the player.
        final tabs = Theme(
          data: theme,
          child: MiniPlayerLayer(
            enabled: !reader && !listenCard,
            onRoom: onRoom,
            page: navigationShell.currentIndex,
            child: navigationShell,
          ),
        );
        return context.isCupertino
            ? GlassShell(
                bottomBar: bottomBar,
                destinations: destinations,
                index: index,
                onSelected: (index) => _goBranch(ref, shownTabs[index]),
                showAppBar: !reader,
                loading: loading,
                actions: actions,
                showNavigation: !immersive,
                overContent: reader,
                child: tabs,
              )
            : MaterialShell(
                bottomBar: bottomBar,
                destinations: destinations,
                index: index,
                onSelected: (index) => _goBranch(ref, shownTabs[index]),
                showAppBar: !reader,
                loading: loading,
                actions: actions,
                showNavigation: !immersive,
                overContent: reader,
                child: tabs,
              );
      }

      final shortcuts = <PhysicalKeyboardKey, VoidCallback>{
        for (final (i, _) in shownTabs.indexed.take(_digits.length))
          _digits[i]: () => _goBranch(ref, shownTabs[i]),
        if (reader && features.has(AppFeature.quranSearch))
          PhysicalKeyboardKey.keyF: () =>
              unawaited(openReaderRoute(context, ref, AppRoute.quranSearch)),
      };

      return PopScope(
        // Back never closes the app by accident. Sheets and pushed routes sit
        // above the shell and dismiss normally. At the shell: immersive
        // reading restores its controls, another tab returns to the Mushaf,
        // and only back on the Mushaf asks whether to close.
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (immersive) {
            ref.read(readerImmersiveProvider.notifier).exit();
          } else if (!reader) {
            _goBranch(ref, AppRoute.tabs.indexOf(AppRoute.reader));
          } else {
            unawaited(_confirmExit(context));
          }
        },
        child: KeepScreenAwake(
          enabled: reader,
          child: AppKeys(
            bindings: shortcuts,
            child: SnackBarsAboveMiniPlayer(builder: chrome),
          ),
        ),
      );
    },
  );

  void _sayPackStopped(BuildContext context, PackFailure failure) {
    final l10n = context.l10n;
    final name = failure.edition.name(l10n.localeName);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      AppSnackBar(
        failure.noInternet
            ? l10n.packNoInternetMessage(name)
            : l10n.packStoppedMessage(name),
        duration: AppTokens.snackBarLong,
        action: SnackBarAction(
          label: l10n.retry,
          onPressed: () {
            if (context.mounted) unawaited(startPack(context, failure.edition));
          },
        ),
      ),
    );
  }

  Future<void> _confirmExit(BuildContext context) async {
    final l10n = context.l10n;
    final close = await AppConfirmSheet.show(
      context: context,
      title: l10n.exitTitle,
      message: l10n.exitBody,
      confirmLabel: l10n.exitClose,
      cancelLabel: l10n.exitStay,
      icon: Icons.exit_to_app_rounded,
    );
    if (close) await SystemNavigator.pop();
  }

  void _goBranch(WidgetRef ref, int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
    unawaited(
      ref.read(lastTabRepositoryProvider).save(AppRoute.tabs[index].path),
    );
  }
}
