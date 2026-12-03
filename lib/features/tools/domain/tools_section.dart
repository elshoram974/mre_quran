import '../../adhkar/domain/adhkar_collection.dart';

/// The sections of the Tools tab, in the order the tab shows them.
enum ToolsSection {
  /// The tab's features (`ToolsFeature`): the nearest mosques, the Qibla,
  /// the prayer alarms. Not a page of its own: its results open them, and it
  /// comes first, as a search for one of them names it.
  features,

  /// The prayer guide: how each prayer is prayed.
  prayer,

  /// The day's adhkar.
  adhkar,

  /// Duas for a need or an occasion.
  duas;

  /// The sections with a page of their own, shown as the tab's large tiles.
  static const List<ToolsSection> pages = [prayer, adhkar, duas];

  /// The section that shows the groups of [section].
  static ToolsSection of(AdhkarSection section) => switch (section) {
    AdhkarSection.adhkar => adhkar,
    AdhkarSection.duas => duas,
  };
}
