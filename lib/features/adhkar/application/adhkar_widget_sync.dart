import 'dart:ui' show Locale;

import 'package:flutter/services.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../core/notifications/reminder_payload.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/digits_provider.dart';
import 'adhkar_providers.dart';

/// Localized content rendered by the native suggested-dhikr home widget.
class AdhkarWidgetData {
  /// Creates the native widget payload.
  const AdhkarWidgetData({
    required this.label,
    required this.title,
    required this.done,
    required this.total,
    required this.fraction,
    required this.payload,
    required this.rtl,
    this.progressLabel,
    this.useArabicDigits,
    this.tasbihLabel,
    this.tasbihResetLabel,
    this.tasbihCountLabel,
  });

  /// What the widget shows for [target], in [language] (`ar` or `en`) and
  /// the digits the widgets use: the words, the numbers and the direction.
  /// With nothing left to read it says so, and its bar is full.
  factory AdhkarWidgetData.forTarget(
    AdhkarWidgetTarget target, {
    required String language,
    required bool arabicDigits,
  }) {
    final l10n = lookupAppLocalizations(Locale(language));
    final collection = target.collection;
    return AdhkarWidgetData(
      label: collection == null
          ? l10n.toolsAdhkar
          : target.resuming
          ? l10n.adhkarResume
          : l10n.adhkarSuggested,
      title: collection?.title(language) ?? l10n.adhkarAllDoneToday,
      done: target.doneEntries,
      total: target.totalEntries,
      fraction: target.fraction,
      payload: collection == null
          ? ReminderPayload.adhkarHome
          : ReminderPayload.forCollection(collection.id),
      rtl: language == 'ar',
      progressLabel: collection == null
          ? '\u2713'
          : l10n.adhkarProgress(
              formatDigits(target.doneEntries, arabic: arabicDigits),
              formatDigits(target.totalEntries, arabic: arabicDigits),
            ),
      useArabicDigits: arabicDigits,
      tasbihLabel: l10n.widgetTasbih,
      tasbihResetLabel: l10n.widgetTasbihReset,
      tasbihCountLabel: l10n.widgetTasbihCount,
    );
  }

  /// Whether this is a suggestion or an active list to resume.
  final String label;

  /// Localized collection title.
  final String title;

  /// Entries finished in the collection, as the app's own progress counts.
  final int done;

  /// Entries required to finish the collection.
  final int total;

  /// Share of the collection's repeats said, 0 to 1: what the bar fills to.
  /// Not [done] over [total], which counts whole entries.
  final double fraction;

  /// What a tap opens in the app.
  final String payload;

  /// Direction of the app's selected language.
  final bool rtl;

  /// Localized progress text using the app's digit preference.
  final String? progressLabel;

  /// Native tasbih presentation follows the app's digit preference.
  final bool? useArabicDigits;

  /// Localized native tasbih labels.
  final String? tasbihLabel;
  final String? tasbihResetLabel;
  final String? tasbihCountLabel;

  Map<String, Object> toMap() => {
    'label': label,
    'title': title,
    'done': done,
    'total': total,
    'fraction': fraction,
    'payload': payload,
    'rtl': rtl,
    'progressLabel': ?progressLabel,
    'useArabicDigits': ?useArabicDigits,
    'tasbihLabel': ?tasbihLabel,
    'tasbihResetLabel': ?tasbihResetLabel,
    'tasbihCountLabel': ?tasbihCountLabel,
  };
}

/// Shares the current suggested adhkar list with Android and iOS widgets.
final class AdhkarWidgetSync {
  AdhkarWidgetSync._();

  static const _channel = MethodChannel('net.mrecode.mre_quran/adhkar_widget');

  /// Replaces native widget data, or clears it while adhkar are unavailable.
  static Future<void> update(AdhkarWidgetData? data) async {
    try {
      await _channel.invokeMethod<void>('update', data?.toMap());
    } on MissingPluginException {
      // Native home widgets exist only on Android and iOS.
    } on PlatformException catch (error) {
      AppLogger.debug('Adhkar widget update failed: ${error.code}');
    }
  }
}
