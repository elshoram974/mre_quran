import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/book_end.dart';

/// The end of the Mushaf the open reader stands at, or null inside the book
/// and while it is closed. The pager reports it; the closing hint follows it.
final readerBookEndProvider =
    NotifierProvider.autoDispose<ReaderBookEndNotifier, BookEnd?>(
      ReaderBookEndNotifier.new,
    );

/// Owns [readerBookEndProvider].
class ReaderBookEndNotifier extends Notifier<BookEnd?> {
  @override
  BookEnd? build() => null;

  /// The book now stands at [end].
  void report(BookEnd? end) => state = end;
}
