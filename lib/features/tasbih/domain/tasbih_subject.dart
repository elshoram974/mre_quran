import 'package:meta/meta.dart';

/// What is being counted: nothing in particular, a dhikr of the adhkar, or
/// words the person wrote. Its [key] names its count in the saved state.
@immutable
class TasbihSubject {
  const TasbihSubject._(this.key, this.text);

  /// A dhikr of the adhkar's library: the list [collectionId] and the
  /// dhikr's [order] in it, with its [text] as it is read.
  factory TasbihSubject.library({
    required String collectionId,
    required int order,
    required String text,
  }) => TasbihSubject._('lib:$collectionId:$order', text.trim());

  /// Words the person wrote, with the spaces between them made single; the
  /// free count when nothing is left.
  factory TasbihSubject.custom(String text) {
    final words = text.trim().replaceAll(RegExp(r'\s+'), ' ');
    return words.isEmpty ? free : TasbihSubject._('custom:$words', words);
  }

  /// Counting with no dhikr named.
  static const TasbihSubject free = TasbihSubject._('free', '');

  /// The subject saved as [key] with [text], or null when [key] is not one
  /// this version writes.
  static TasbihSubject? restore(String key, String text) {
    if (key == free.key) return free;
    if (key.startsWith('lib:') || key.startsWith('custom:')) {
      return TasbihSubject._(key, text);
    }
    return null;
  }

  /// Names the count in the saved state.
  final String key;

  /// The words, empty for the free count.
  final String text;

  /// Whether no dhikr is named.
  bool get isFree => key == free.key;

  @override
  bool operator ==(Object other) =>
      other is TasbihSubject && other.key == key && other.text == text;

  @override
  int get hashCode => Object.hash(key, text);
}

/// How far a lap goes before the counter says it is done.
enum TasbihTarget {
  /// Thirty-three, as after the prayer.
  thirtyThree(33),

  /// Ninety-nine.
  ninetyNine(99),

  /// One hundred.
  hundred(100),

  /// No target: the count only goes up.
  free(null);

  const TasbihTarget(this.size);

  /// The count that makes a lap, or null for none.
  final int? size;

  /// The target saved as [name]; thirty-three for anything else.
  static TasbihTarget byName(Object? name) => values.firstWhere(
    (target) => target.name == name,
    orElse: () => thirtyThree,
  );
}
