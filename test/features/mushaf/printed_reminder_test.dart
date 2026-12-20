import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/domain/printed_reminder.dart';

void main() {
  const introduced = PrintedReminderMemory(introduced: true);

  PrintedReminderMemory printed(PrintedReminderMemory memory) =>
      memory.opened(readingText: false, standingIn: false);
  PrintedReminderMemory typeset(PrintedReminderMemory memory) =>
      memory.opened(readingText: true, standingIn: false);

  test('the first opening ever is a time to offer', () {
    expect(printed(const PrintedReminderMemory()).dueAtOpening, isTrue);
    expect(printed(introduced).dueAtOpening, isFalse);
  });

  test('text standing in makes it one, until offered with the internet', () {
    final standing = introduced.opened(readingText: true, standingIn: true);
    expect(standing.dueAtOpening, isTrue);
    expect(printed(standing.offered(offline: true)).dueAtOpening, isTrue);
    expect(printed(standing.offered(offline: false)).dueAtOpening, isFalse);
  });

  test('the third opening in a row on the typeset text is one', () {
    final second = typeset(typeset(introduced));
    expect(second.dueAtOpening, isFalse);
    expect(typeset(second).dueAtOpening, isTrue);
    expect(typeset(printed(second)).dueAtOpening, isFalse);
    expect(
      typeset(typeset(second).offered(offline: false)).dueAtOpening,
      isFalse,
    );
  });
}
