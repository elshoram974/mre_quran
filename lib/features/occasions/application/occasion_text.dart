import '../../../l10n/generated/app_localizations.dart';
import '../domain/occasions.dart';

/// What an occasion is called and what its reminder says.
abstract final class OccasionText {
  /// Its name.
  static String name(AppLocalizations l10n, Occasion occasion) =>
      switch (occasion) {
        Occasion.hijriNewYear => l10n.occasionNewYear,
        Occasion.ashura => l10n.occasionAshura,
        Occasion.israMiraj => l10n.occasionIsraMiraj,
        Occasion.ramadan => l10n.occasionRamadan,
        Occasion.lastTenNights => l10n.occasionLastTen,
        Occasion.zakatAlFitr => l10n.occasionZakatFitr,
        Occasion.eidAlFitr => l10n.occasionEidFitr,
        Occasion.dhulHijjahTen => l10n.occasionDhulHijjah,
        Occasion.arafah => l10n.occasionArafah,
        Occasion.eidAlAdha => l10n.occasionEidAdha,
      };

  /// The words of its reminder, the evening before; empty for one that has no
  /// reminder of its own.
  static String notice(AppLocalizations l10n, Occasion occasion) =>
      switch (occasion) {
        Occasion.hijriNewYear => l10n.occasionNewYearNotice,
        Occasion.israMiraj => l10n.occasionIsraMirajNotice,
        Occasion.ramadan => l10n.occasionRamadanNotice,
        Occasion.lastTenNights => l10n.occasionLastTenNotice,
        Occasion.zakatAlFitr => l10n.occasionZakatFitrNotice,
        Occasion.dhulHijjahTen => l10n.occasionDhulHijjahNotice,
        Occasion.ashura ||
        Occasion.eidAlFitr ||
        Occasion.arafah ||
        Occasion.eidAlAdha => '',
      };
}
