import 'package:meta/meta.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';

/// A recitation tradition (riwaya) that has reciters, tied to a mushaf edition.
@immutable
class Qiraa {
  /// Creates a qiraa.
  const Qiraa({required this.id, required this.editionId, required this.names});

  /// Stable identifier, for example `hafs`.
  final String id;

  /// The [MushafEdition.id] this qiraa is read with.
  final String editionId;

  /// Display names keyed by language code (`ar`, `en`).
  final Map<String, String> names;

  /// The name in [languageCode], falling back to Arabic.
  String name(String languageCode) => names[languageCode] ?? names['ar']!;

  /// Hafs from Asim.
  static final Qiraa hafs = Qiraa(
    id: 'hafs',
    editionId: MushafEditions.hafs.id,
    names: const {'ar': 'حفص عن عاصم', 'en': 'Hafs from Asim'},
  );

  /// Warsh from Nafi.
  static final Qiraa warsh = Qiraa(
    id: 'warsh',
    editionId: MushafEditions.warsh.id,
    names: const {'ar': 'ورش عن نافع', 'en': "Warsh from Nafi'"},
  );

  /// Every qiraa that has reciters.
  static final List<Qiraa> all = [hafs, warsh];

  /// The qiraa read with [editionId], or null when it has no reciters.
  static Qiraa? forEdition(String editionId) {
    for (final Qiraa q in all) {
      if (q.editionId == editionId) return q;
    }
    return null;
  }

  /// The qiraa with [id]. Throws [StateError] when unknown.
  static Qiraa byId(String id) {
    for (final Qiraa q in all) {
      if (q.id == id) return q;
    }
    throw StateError('Unknown qiraa: $id');
  }

  @override
  bool operator ==(Object other) => other is Qiraa && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Qiraa($id)';
}
