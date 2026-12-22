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

  /// Shu'bah from Asim.
  static final Qiraa shubah = Qiraa(
    id: 'shubah',
    editionId: MushafEditions.shubah.id,
    names: const {'ar': 'شعبة عن عاصم', 'en': "Shu'bah from Asim"},
  );

  /// Qalun from Nafi.
  static final Qiraa qalon = Qiraa(
    id: 'qalon',
    editionId: MushafEditions.qalon.id,
    names: const {'ar': 'قالون عن نافع', 'en': "Qalun from Nafi'"},
  );

  /// Al-Duri from Abu Amr.
  static final Qiraa douri = Qiraa(
    id: 'douri',
    editionId: MushafEditions.douri.id,
    names: const {'ar': 'الدوري عن أبي عمرو', 'en': 'Al-Duri from Abu Amr'},
  );

  /// Every qiraa that has reciters, in the order of the Mushaf editions.
  static final List<Qiraa> all = [hafs, shubah, warsh, qalon, douri];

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
