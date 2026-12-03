import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/tools_section.dart';

/// How a section of the Tools tab is shown: its name, its glyph, and the page
/// it opens.
extension ToolsSectionView on ToolsSection {
  /// The section's name, also the label of a search result from it.
  String label(AppLocalizations l10n) => switch (this) {
    ToolsSection.features => l10n.toolsFeatures,
    ToolsSection.prayer => l10n.toolsPrayer,
    ToolsSection.adhkar => l10n.toolsAdhkar,
    ToolsSection.duas => l10n.toolsDuas,
  };

  /// The section's glyph.
  IconData get icon => switch (this) {
    ToolsSection.features => Icons.apps_outlined,
    ToolsSection.prayer => Icons.mosque_outlined,
    ToolsSection.adhkar => Icons.volunteer_activism_outlined,
    ToolsSection.duas => Icons.front_hand_outlined,
  };

  /// The section's page.
  AppRoute get route => switch (this) {
    ToolsSection.features => AppRoute.tools,
    ToolsSection.prayer => AppRoute.prayerGuide,
    ToolsSection.adhkar => AppRoute.toolsAdhkar,
    ToolsSection.duas => AppRoute.toolsDuas,
  };

  /// The hint of a search of this section alone.
  String searchHint(AppLocalizations l10n) => switch (this) {
    ToolsSection.features => l10n.toolsSearchHint,
    ToolsSection.prayer => l10n.prayerGuideSearchHint,
    ToolsSection.adhkar => l10n.adhkarSearchHint,
    ToolsSection.duas => l10n.duasSearchHint,
  };

  /// What a search of this section alone says before anything is typed.
  String searchPrompt(AppLocalizations l10n) => switch (this) {
    ToolsSection.features => l10n.toolsSearchPrompt,
    ToolsSection.prayer => l10n.prayerGuideSearchPrompt,
    ToolsSection.adhkar => l10n.adhkarSearchPrompt,
    ToolsSection.duas => l10n.duasSearchPrompt,
  };
}
