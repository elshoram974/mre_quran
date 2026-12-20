import 'package:shared_preferences/shared_preferences.dart';

import '../domain/printed_reminder.dart';

/// Keeps what is remembered about offering the printed Mushaf.
abstract interface class PrintedReminderRepository {
  /// What was last kept, or a first run's.
  Future<PrintedReminderMemory> load();

  /// Keeps [memory].
  Future<void> save(PrintedReminderMemory memory);
}

/// [PrintedReminderRepository] in the app's preferences.
class LocalPrintedReminderRepository implements PrintedReminderRepository {
  /// Creates the repository over [preferences].
  LocalPrintedReminderRepository(this._preferences);

  final SharedPreferencesAsync _preferences;

  static const String _introducedKey = 'mushaf.reminder.introduced';
  static const String _outageKey = 'mushaf.reminder.outage';
  static const String _textOpensKey = 'mushaf.reminder.text_opens';

  @override
  Future<PrintedReminderMemory> load() async => PrintedReminderMemory(
    introduced: await _preferences.getBool(_introducedKey) ?? false,
    outage: await _preferences.getBool(_outageKey) ?? false,
    textOpens: await _preferences.getInt(_textOpensKey) ?? 0,
  );

  @override
  Future<void> save(PrintedReminderMemory memory) async {
    await _preferences.setBool(_introducedKey, memory.introduced);
    await _preferences.setBool(_outageKey, memory.outage);
    await _preferences.setInt(_textOpensKey, memory.textOpens);
  }
}
