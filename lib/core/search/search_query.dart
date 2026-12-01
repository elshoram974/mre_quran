import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How long typing must pause before the text is searched.
const Duration searchPause = Duration(milliseconds: 200);

/// The text a search page looks for: what was typed, once typing pauses for
/// [searchPause], so a word typed quickly is searched, and its results laid
/// out, once instead of at every letter. An empty field and a submitted query
/// take effect at once.
///
/// The page sends what is typed with [type] and [submit], and searches what
/// the state says.
class SearchQuery extends Notifier<String> {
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
