import '../../adhkar/domain/adhkar_collection.dart';

/// The sections of the Tools tab, in the order the tab shows them.
enum ToolsSection {
  /// The prayer guide: how each prayer is prayed.
  prayer,

  /// The day's adhkar.
  adhkar,

  /// Duas for a need or an occasion.
  duas;

  /// The section that shows the groups of [section].
  static ToolsSection of(AdhkarSection section) => switch (section) {
    AdhkarSection.adhkar => adhkar,
    AdhkarSection.duas => duas,
  };
}
