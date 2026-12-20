import 'package:mre_quran/features/mushaf/data/printed_reminder_repository.dart';
import 'package:mre_quran/features/mushaf/domain/printed_reminder.dart';

/// What the reader remembers about offering the printed Mushaf, kept in
/// memory.
class MemoryPrintedReminderRepository implements PrintedReminderRepository {
  /// A first run's memory unless set.
  PrintedReminderMemory memory = const PrintedReminderMemory();

  @override
  Future<PrintedReminderMemory> load() async => memory;

  @override
  Future<void> save(PrintedReminderMemory value) async => memory = value;
}
