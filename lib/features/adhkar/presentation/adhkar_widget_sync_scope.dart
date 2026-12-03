import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notifications/reminder_payload.dart';
import '../../../core/time/ticking_clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/settings_provider.dart';
import '../../settings/application/digits_provider.dart';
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
      ref.listenManual(adhkarProgressProvider, (_, _) => _scheduleSync()),
      // The list to suggest, and what it waits for, move with the prayers.
      ref.listenManual(afterPrayerProvider, (_, _) => _scheduleSync()),
      ref.listenManual(suggestedCollectionProvider, (_, _) => _scheduleSync()),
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
    final catalog = ref.read(adhkarCatalogProvider).value;
    final progress = ref.read(adhkarProgressProvider).value;
    final now = ref.read(clockProvider)();
    final settings = ref.read(settingsProvider).value;
    if (catalog == null || progress == null || settings == null) {
      return AdhkarWidgetSync.update(null);
    }
    final settled = progress.settle(catalog.collections, now);
    // Where the person stopped comes first: the prayer list being said, else
    // the list they last counted in and did not finish; only then the one
    // suggested for the hour. Its progress is what the widget's bar shows.
    final after = ref.read(afterPrayerProvider);
    final resuming =
        ref.read(activeSessionProvider) ??
        settled.lastInProgress(catalog.collections, afterPrayer: after);
    final collection = resuming ?? ref.read(suggestedCollectionProvider);
    if (collection == null) return AdhkarWidgetSync.update(null);
    // The widgets speak their own language when one was chosen for them:
    // the words, the digits and the way the text reads.
    final language = settings.widgetLanguage;
    final l10n = lookupAppLocalizations(Locale(language));
    final arabicDigits = settings.widgetArabicDigits;
    return AdhkarWidgetSync.update(
      AdhkarWidgetData(
        label: resuming == null ? l10n.adhkarSuggested : l10n.adhkarResume,
        title: collection.title(language),
        done: settled.doneRepeats(collection, afterPrayer: after),
        total: collection.requiredRepeats(afterPrayer: after),
        payload: ReminderPayload.forCollection(collection.id),
        rtl: language == 'ar',
        progressLabel: l10n.adhkarProgress(
          formatDigits(
            settled.doneRepeats(collection, afterPrayer: after),
            arabic: arabicDigits,
          ),
          formatDigits(
            collection.requiredRepeats(afterPrayer: after),
            arabic: arabicDigits,
          ),
        ),
        useArabicDigits: arabicDigits,
        tasbihLabel: l10n.widgetTasbih,
        tasbihResetLabel: l10n.widgetTasbihReset,
        tasbihCountLabel: l10n.widgetTasbihCount,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
