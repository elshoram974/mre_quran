import '../../../l10n/generated/app_localizations.dart';
import '../domain/adhkar_collection.dart';

/// What a section of the adhkar is called, and what its search field says.
extension AdhkarSectionText on AdhkarSection {
  /// The section's name.
  String title(AppLocalizations l10n) => switch (this) {
    AdhkarSection.adhkar => l10n.toolsAdhkar,
    AdhkarSection.duas => l10n.toolsDuas,
  };

  /// The hint of the section's search field.
  String searchHint(AppLocalizations l10n) => switch (this) {
    AdhkarSection.adhkar => l10n.adhkarSearchHint,
    AdhkarSection.duas => l10n.duasSearchHint,
  };
}
