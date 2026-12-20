import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../data/printed_reminder_repository.dart';
import '../domain/printed_reminder.dart';
import 'printed_fallback.dart';

/// Provides what is remembered about offering the printed Mushaf.
final printedReminderRepositoryProvider = Provider<PrintedReminderRepository>(
  (ref) => LocalPrintedReminderRepository(SharedPreferencesAsync()),
);

/// The occasion on which the printed Mushaf is waiting to be offered, or null
/// when there is none. The reader makes the offer once it is on screen.
final printedReminderProvider =
    NotifierProvider<PrintedReminder, PrintedReminderOccasion?>(
      PrintedReminder.new,
    );

/// Decides when the printed Mushaf is offered for download: when the app is
/// first opened, when the internet is missed, when it comes back, and after
/// opening on the typeset text a few times ([PrintedReminderMemory]).
///
/// Each occasion comes at most once a run. When nothing can be remembered,
/// nothing is offered, rather than the offer coming every time.
class PrintedReminder extends Notifier<PrintedReminderOccasion?> {
  final Set<PrintedReminderOccasion> _used = {};
  Future<PrintedReminderMemory?>? _loading;
  PrintedReminderMemory? _memory;
  bool _opened = false;

  @override
  PrintedReminderOccasion? build() {
    ref.listen(printedFallbackProvider, (_, event) {
      switch (event?.change) {
        case PrintedFallbackChange.toText || PrintedFallbackChange.toTextChosen:
          unawaited(outage());
        case PrintedFallbackChange.toPrinted:
          unawaited(back());
        // Every page is there, or the person chose: nothing to offer.
        case PrintedFallbackChange.toPrintedSaved ||
            PrintedFallbackChange.toSavedReading ||
            null:
      }
    });
    return null;
  }

  Future<PrintedReminderMemory?> _load() async {
    await (_loading ??= () async {
      try {
        return _memory = await ref
            .read(printedReminderRepositoryProvider)
            .load();
      } on Object catch (error) {
        AppLogger.debug('Reminder memory unreadable: ${error.runtimeType}');
        return null;
      }
    }());
    return _memory;
  }

  Future<void> _keep(PrintedReminderMemory memory) async {
    if (memory == _memory) return;
    _memory = memory;
    try {
      await ref.read(printedReminderRepositoryProvider).save(memory);
    } on Object catch (error) {
      AppLogger.debug('Reminder memory not kept: ${error.runtimeType}');
    }
  }

  void _raise(PrintedReminderOccasion occasion) {
    if (ref.mounted && !_used.contains(occasion)) state = occasion;
  }

  /// The reader opened for the first time this run. [readingText]: on the
  /// typeset text; [standingIn]: and only because there was no internet. Later
  /// calls do nothing.
  Future<void> opened({
    required bool readingText,
    required bool standingIn,
  }) async {
    if (_opened) return;
    _opened = true;
    final before = await _load();
    if (before == null) return;
    final memory = before.opened(
      readingText: readingText,
      standingIn: standingIn,
    );
    await _keep(memory);
    if (memory.dueAtOpening) _raise(PrintedReminderOccasion.opening);
  }

  /// A printed page could not be had for want of the internet.
  Future<void> outage() async {
    final memory = await _load();
    if (memory == null) return;
    await _keep(memory.copyWith(outage: true));
    _raise(PrintedReminderOccasion.outage);
  }

  /// The internet is back. Offered only for an outage not yet offered with
  /// the internet there: text left over from the last run turns back to the
  /// printed pages as soon as the app opens, after the opening's own offer.
  Future<void> back() async {
    final memory = await _load();
    if (memory?.outage ?? false) _raise(PrintedReminderOccasion.back);
  }

  /// Whether an outage may still be offered on this run.
  bool get watchesOutage => !_used.contains(PrintedReminderOccasion.outage);

  /// The waiting offer is being made. [offline]: without the internet.
  Future<void> offered({required bool offline}) async {
    final occasion = state;
    final memory = _memory;
    if (occasion == null || memory == null) return;
    // Said without the internet, this is also the outage's offer.
    _used.addAll([occasion, if (offline) PrintedReminderOccasion.outage]);
    state = null;
    await _keep(memory.offered(offline: offline));
  }

  /// There is nothing to offer: the Mushaf is on the device or on its way, or
  /// the person turned the offer off.
  void drop() => state = null;
}
