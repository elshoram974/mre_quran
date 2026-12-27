import 'ayah_words.dart';
import 'video_screens.dart';

/// An ayah's [words] cut after each place a reciter may stop: what a video
/// may start from and stop after.
List<WordSpan> videoPhrases(List<String> words) {
  final phrases = <WordSpan>[];
  var from = 0;
  for (var i = 0; i < words.length; i++) {
    if (i == words.length - 1 || isStop(words[i])) {
      phrases.add((from: from, to: i + 1));
      from = i + 1;
    }
  }
  return phrases;
}
