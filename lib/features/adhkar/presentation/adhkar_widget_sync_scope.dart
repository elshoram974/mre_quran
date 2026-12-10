import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/settings_provider.dart';
import '../application/adhkar_providers.dart';
import '../application/adhkar_widget_sync.dart';

/// Keeps the native suggested-dhikr widget in step with saved adhkar progress.
class AdhkarWidgetSyncScope extends ConsumerStatefulWidget {
  const AdhkarWidgetSyncScope({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AdhkarWidgetSyncScope> createState() =>
      _AdhkarWidgetSyncScopeState();
}

class _AdhkarWidgetSyncScopeState extends ConsumerState<AdhkarWidgetSyncScope> {
  final List<ProviderSubscription<dynamic>> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    _subscriptions.addAll([
      ref.listenManual(adhkarCatalogProvider, (_, _) => _scheduleSync()),
      // One state decides what the widget shows: the list, how far it is,
      // and whether every list is done. It moves with each count, the
      // finish action, a new day or prayer, and the prayer times.
      ref.listenManual(adhkarWidgetTargetProvider, (_, _) => _scheduleSync()),
      ref.listenManual(
        settingsProvider.select((value) => value.value?.localeCode),
        (_, _) => _scheduleSync(),
      ),
      ref.listenManual(
        settingsProvider.select((value) => value.value?.useArabicDigits),
        (_, _) => _scheduleSync(),
      ),
      ref.listenManual(
        settingsProvider.select((value) => value.value?.widgetLanguage),
        (_, _) => _scheduleSync(),
      ),
    ]);
  }

  bool _syncScheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Localizations.maybeLocaleOf(context);
    _scheduleSync();
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.close();
    }
    super.dispose();
  }

  void _scheduleSync() {
    if (_syncScheduled) return;
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      if (!mounted ||
          Localizations.of<AppLocalizations>(context, AppLocalizations) ==
              null) {
        return;
      }
      unawaited(_sync());
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _sync() {
    if (!ref.read(featuresProvider).has(AppFeature.homeWidgets)) {
      return Future.value();
    }
    final target = ref.read(adhkarWidgetTargetProvider);
    final settings = ref.read(settingsProvider).value;
    if (target == null || settings == null) {
      return AdhkarWidgetSync.update(null);
    }
    return AdhkarWidgetSync.update(
      AdhkarWidgetData.forTarget(
        target,
        language: settings.widgetLanguage,
        arabicDigits: settings.widgetArabicDigits,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
