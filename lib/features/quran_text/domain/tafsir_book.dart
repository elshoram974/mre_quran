import 'package:meta/meta.dart';

/// A surah's file of a [TafsirBook]: its size and SHA-256.
typedef TafsirFile = ({int bytes, String sha256});

/// What a book says of an ayah, and the run of ayahs, [first] to [last],
/// it explains together with that one.
typedef TafsirPassage = ({String text, int first, int last});

/// A classical tafsir the app downloads a surah at a time, as described in
/// `assets/quran/tafsir/books.json` (built by `tool/build_tafsir_books.py`).
/// Its details are in Arabic, as the book is.
@immutable
class TafsirBook {
  /// Creates the book.
  const TafsirBook({
    required this.id,
    required this.title,
    required this.author,
    required this.edition,
    required this.version,
    required this.files,
  });

  /// Reads one book of the catalogue.
  factory TafsirBook.fromJson(Map<String, Object?> json) => TafsirBook(
    id: json['id']! as String,
    title: json['title']! as String,
    author: json['author']! as String,
    edition: json['edition']! as String,
    version: json['version']! as String,
    files: List.unmodifiable([
      for (final file in json['files']! as List<Object?>)
        if (file case [final int bytes, final String sha256])
          (bytes: bytes, sha256: sha256),
    ]),
  );

  /// Its folder on the server and on the device.
  final String id;

  /// The book's name.
  final String title;

  /// Who wrote it, and when they died.
  final String author;

  /// The printed edition its words are of.
  final String edition;

  /// The version of the data it was built from, which its credit states.
  final String version;

  /// The file of each surah, in the Mushaf's order.
  final List<TafsirFile> files;
}

/// The passages of one surah of a [TafsirBook]: each once, and which of them
/// explains each ayah.
@immutable
class TafsirSurah {
  /// Creates the surah of [texts], with [ayahs] the passage of each ayah.
  const TafsirSurah({required this.texts, required this.ayahs});

  /// Reads a surah's file.
  factory TafsirSurah.fromJson(Map<String, Object?> json) => TafsirSurah(
    texts: List.unmodifiable((json['texts']! as List<Object?>).cast<String>()),
    ayahs: List.unmodifiable((json['ayahs']! as List<Object?>).cast<int>()),
  );

  /// The passages, their quotes from the Quran wrapped as `Tafsir.parse`
  /// reads them.
  final List<String> texts;

  /// For each ayah, its passage's place in [texts]; -1 when the book says
  /// nothing of it.
  final List<int> ayahs;

  /// What the book says of [ayah]; null when it says nothing.
  TafsirPassage? passageOf(int ayah) {
    if (ayah < 1 || ayah > ayahs.length) return null;
    final index = ayahs[ayah - 1];
    if (index < 0 || index >= texts.length) return null;
    var first = ayah;
    while (first > 1 && ayahs[first - 2] == index) {
      first--;
    }
    var last = ayah;
    while (last < ayahs.length && ayahs[last] == index) {
      last++;
    }
    return (text: texts[index], first: first, last: last);
  }
}
