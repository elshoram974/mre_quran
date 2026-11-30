import 'dart:async';
import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/quran_search.dart';
import 'quran_text_providers.dart';

/// Runs [work] and completes with its result.
typedef SearchRunner = Future<R> Function<R>(FutureOr<R> Function() work);

/// Where a search runs: on a background isolate, so reading every ayah never
/// holds up a frame. Widget tests, whose clock is fake and cannot wait for an
/// isolate, override it to run the search in place.
final searchRunnerProvider = Provider<SearchRunner>((ref) => Isolate.run);

/// How long typing must pause before the text is searched.
const Duration searchPause = Duration(milliseconds: 200);

/// The text being searched: what was typed, once typing pauses for
/// [searchPause]. An empty field and a submitted query take effect at once.
final quranSearchQueryProvider =
    NotifierProvider.autoDispose<QuranSearchQuery, String>(
      QuranSearchQuery.new,
    );

/// Holds the query of the search page, waiting for typing to pause.
class QuranSearchQuery extends Notifier<String> {
  Timer? _pause;

  @override
  String build() {
    ref.onDispose(() => _pause?.cancel());
    return '';
  }

  /// Takes the field's [text] as typed: searched once typing pauses.
  void type(String text) {
    _pause?.cancel();
    if (text.trim().isEmpty) {
      state = '';
    } else {
      _pause = Timer(searchPause, () => state = text);
    }
  }

  /// Takes [text] as submitted from the keyboard: searched at once.
  void submit(String text) {
    _pause?.cancel();
    state = text;
  }
}

/// A search and the query it answers.
typedef QuranSearchResults = ({String query, QuranSearchOutcome outcome});

/// Results of the current query, worked out by [searchRunnerProvider], so
/// neither a keystroke nor a rebuild of the page runs a search on the main
/// isolate. While a new query runs, the previous results stay readable.
final quranSearchResultsProvider =
    FutureProvider.autoDispose<QuranSearchResults>((ref) async {
      final query = ref.watch(quranSearchQueryProvider);
      if (query.trim().isEmpty) {
        return (query: '', outcome: QuranSearchOutcome.empty);
      }
      final search = await ref.watch(quranSearchProvider.future);
      final run = ref.watch(searchRunnerProvider);
      return (query: query, outcome: await run(_searchJob(search, query)));
    });

/// The search as a closure holding only what it needs, so it can be sent to
/// another isolate.
QuranSearchOutcome Function() _searchJob(QuranSearch search, String query) =>
    () => search.outcome(query);
