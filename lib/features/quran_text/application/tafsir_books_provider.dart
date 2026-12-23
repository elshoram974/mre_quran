import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/downloads/checked_downloads.dart';
import '../../../core/downloads/wanted_downloads.dart';
import '../data/tafsir_book_store.dart';
import '../domain/tafsir_book.dart';

/// The catalogue of the classical tafsirs.
const String tafsirCatalogueAsset = 'assets/quran/tafsir/books.json';

/// Reads the catalogue's file. Tests replace it.
final tafsirCatalogueProvider = Provider<Future<String> Function()>(
  (ref) =>
      () => rootBundle.loadString(tafsirCatalogueAsset),
);

/// The classical tafsirs on offer beside Al-Muyassar, in the order they are
/// listed.
final tafsirBooksProvider = FutureProvider<List<TafsirBook>>((ref) async {
  final source = await ref.read(tafsirCatalogueProvider)();
  final json = jsonDecode(source) as Map<String, Object?>;
  return [
    for (final book in json['books']! as List<Object?>)
      TafsirBook.fromJson(book! as Map<String, Object?>),
  ];
});

/// Where their surahs are kept. Tests replace it.
final tafsirBookStoreProvider = Provider<TafsirBookStore>(
  (ref) => TafsirBookStore(
    downloads: ref.watch(checkedDownloadsProvider),
    wanted: ref.watch(wantedDownloadsProvider),
  ),
);

/// One surah of a classical tafsir, downloaded the first time it is read.
/// A download that failed is tried again only when asked for.
final tafsirSurahProvider = FutureProvider.autoDispose
    .family<TafsirSurah, (TafsirBook, int)>((ref, key) {
      final (book, surah) = key;
      return ref.watch(tafsirBookStoreProvider).surah(book, surah);
    }, retry: (_, _) => null);
