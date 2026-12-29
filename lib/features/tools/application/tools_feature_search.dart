import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/search/search_folding.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/tools_feature.dart';
import '../domain/tools_search.dart';
import '../domain/tools_section.dart';

/// The words of a feature of the Tools tab: its name, and the words people
/// look for it by.
extension ToolsFeatureWords on ToolsFeature {
  /// The feature's name.
  String title(AppLocalizations l10n) => switch (this) {
    ToolsFeature.mosques => l10n.mosquesTitle,
    ToolsFeature.qibla => l10n.qiblaTitle,
    ToolsFeature.prayerAlarms => l10n.alarmsTitle,
    ToolsFeature.prayerCalendar => l10n.prayerCalendarTitle,
    ToolsFeature.occasions => l10n.occasionsTitle,
    ToolsFeature.tasbih => l10n.tasbihTitle,
    ToolsFeature.teaching => l10n.teachingTitle,
    ToolsFeature.arbaeen => l10n.arbaeenTitle,
    ToolsFeature.video => l10n.videoToolsTitle,
    ToolsFeature.mushafVideo => l10n.mushafVideoToolsTitle,
    ToolsFeature.listen => l10n.listenToolsTitle,
  };

  /// The other words people look for it by, separated by commas.
  String keywords(AppLocalizations l10n) => switch (this) {
    ToolsFeature.mosques => l10n.mosquesKeywords,
    ToolsFeature.qibla => l10n.qiblaKeywords,
    ToolsFeature.prayerAlarms => l10n.alarmsKeywords,
    ToolsFeature.prayerCalendar => l10n.prayerCalendarKeywords,
    ToolsFeature.occasions => l10n.occasionsKeywords,
    ToolsFeature.tasbih => l10n.tasbihKeywords,
    ToolsFeature.teaching => l10n.teachingKeywords,
    ToolsFeature.arbaeen => l10n.arbaeenKeywords,
    ToolsFeature.video => l10n.videoToolsKeywords,
    ToolsFeature.mushafVideo => l10n.mushafVideoToolsKeywords,
    ToolsFeature.listen => l10n.listenToolsKeywords,
  };
}

/// The features of the Tools tab, found by their names and their keywords in
/// Arabic and English alike, so a word typed in either language finds them
/// whatever the app's language.
class FeaturesToolsSearchSource implements ToolsSearchSource {
  /// Creates the source over what [features] leave on. Without [videos] the
  /// phone cannot make any, and neither way to is offered.
  const FeaturesToolsSearchSource([
    this.features = Features.all,
    this.videos = true,
  ]);

  /// Whether the phone can make videos.
  final bool videos;

  /// What is on.
  final Features features;

  /// The languages whose words are searched.
  static const List<String> _languages = ['ar', 'en'];

  @override
  ToolsSection get section => ToolsSection.features;

  @override
  Future<List<ToolsSearchHit>> search(
    String query, {
    required String languageCode,
  }) async {
    final words = foldForSearch(query).split(' ')
      ..removeWhere((w) => w.isEmpty);
    if (words.isEmpty) return const [];
    final shown = lookupAppLocalizations(Locale(languageCode));
    final all = [
      for (final code in _languages) lookupAppLocalizations(Locale(code)),
    ];
    return [
      for (final feature in ToolsFeature.values)
        if (features.has(feature.appFeature) &&
            (videos || feature.appFeature != AppFeature.ayahVideo) &&
            _matches(feature, all, words))
          ToolsSearchHit(
            title: feature.title(shown),
            target: OpenFeature(feature),
          ),
    ];
  }

  /// Whether every word of the query begins a word of [feature]'s words in
  /// one of [languages], the Arabic article set aside on both sides.
  static bool _matches(
    ToolsFeature feature,
    List<AppLocalizations> languages,
    List<String> words,
  ) {
    final wanted = words.map(_bare).toList();
    for (final l10n in languages) {
      final own = foldForSearch(
        '${feature.title(l10n)} ${feature.keywords(l10n)}',
      ).split(' ').map(_bare).toList();
      if (wanted.every((word) => own.any((each) => each.startsWith(word)))) {
        return true;
      }
    }
    return false;
  }

  /// [word] without the Arabic article, so «المساجد» finds «مساجد» and
  /// «مسجد» finds «المسجد». A short word keeps it: «الم» may be a start.
  static String _bare(String word) =>
      word.length > 3 && word.startsWith('ال') ? word.substring(2) : word;
}
