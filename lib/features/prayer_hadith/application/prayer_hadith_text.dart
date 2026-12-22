import '../../../core/notifications/reminder_payload.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/prayer_hadith.dart';

/// What a prayer hadith says in a notice, on its page and when copied, in the
/// app's language. Its words are Arabic in every language; what is said around
/// them (who narrated it, where it is collected) is the person's.
abstract final class PrayerHadithText {
  /// The title of the notice of [hadith] for the prayer named [prayerName].
  static String title(
    AppLocalizations l10n,
    PrayerHadith hadith,
    String prayerName,
  ) => hadith.moment == HadithMoment.before
      ? l10n.prayerHadithBeforeTitle(prayerName)
      : l10n.prayerHadithAfterTitle(prayerName);

  /// «Narrated by Abu Hurayra».
  static String narrator(AppLocalizations l10n, PrayerHadith hadith) =>
      l10n.prayerHadithNarrator(
        l10n.localeName == 'ar' ? hadith.narratorAr : hadith.narratorEn,
      );

  /// «Recorded by al-Bukhari (160) and Muslim (227)». [number] writes a number
  /// in the digits the person chose.
  static String source(
    AppLocalizations l10n,
    PrayerHadith hadith,
    String Function(int number) number,
  ) {
    final books = [
      for (final ref in hadith.refs)
        switch (ref.collection) {
          HadithCollection.bukhari => l10n.prayerHadithBukhari(
            number(ref.number),
          ),
          HadithCollection.muslim => l10n.prayerHadithMuslim(
            number(ref.number),
          ),
        },
    ];
    return l10n.prayerHadithSource(
      books.length == 1
          ? books.first
          : l10n.prayerHadithTwoBooks(books[0], books[1]),
    );
  }

  /// The line under the words: who narrated them and where they are
  /// collected.
  static String credit(
    AppLocalizations l10n,
    PrayerHadith hadith,
    String Function(int number) number,
  ) => '${narrator(l10n, hadith)} · ${source(l10n, hadith, number)}';

  /// The body of the notice: the words, then their credit.
  static String body(
    AppLocalizations l10n,
    PrayerHadith hadith,
    String Function(int number) number,
  ) => '${hadith.text}\n${credit(l10n, hadith, number)}';

  /// What a tap on the notice opens.
  static String payload(PrayerHadith hadith) =>
      ReminderPayload.prayerHadith(hadith.id);
}
