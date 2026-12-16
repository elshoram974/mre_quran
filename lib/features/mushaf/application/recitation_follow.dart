import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../recitation/application/recitation_controller.dart';
import 'highlighted_ayah_provider.dart';
import 'reading_position_provider.dart';
import 'svg_page_providers.dart';

/// Whether the reader has stopped turning pages with a recitation: the person
/// turned or jumped a page by hand, or switched following off. It lasts until
/// they ask to follow again or the recitation stops; after a turn by hand, the
/// recited ayah coming onto their page is enough.
final readerDetachedProvider = NotifierProvider<ReaderDetachedNotifier, bool>(
  ReaderDetachedNotifier.new,
);

/// Owns whether the reader has been detached from the recitation.
class ReaderDetachedNotifier extends Notifier<bool> {
  // Following was switched off: the recited ayah's page does not undo it.
  bool _held = false;

  @override
  bool build() {
    ref.listen(recitationControllerProvider.select((s) => s.isActive), (
      _,
      active,
    ) {
      if (!active) follow();
    });
    return false;
  }

  /// Says the person turned a page by hand. It matters only while a
  /// recitation is going on.
  void turnedByHand() {
    if (ref.read(recitationControllerProvider).isActive) state = true;
  }

  /// Switches following off, until it is asked for again.
  void stop() {
    _held = true;
    turnedByHand();
  }

  /// Follows again because the recited ayah is on the page in view, unless
  /// following was switched off.
  void rejoin() {
    if (!_held) state = false;
  }

  /// Goes back to following the recitation.
  void follow() {
    _held = false;
    state = false;
  }

  /// Follows the recitation and shows the page of the ayah recited now, its
  /// ayah highlighted in place of one arrived at earlier.
  Future<void> catchUp() async {
    follow();
    ref.read(highlightedAyahProvider.notifier).clear();
    // The reader may not have been opened yet: its saved page is read first,
    // or it would land on top of the recited one.
    await ref.read(readingPositionProvider.future);
    final page = ref.read(recitedPageProvider);
    if (page != null) {
      ref.read(readingPositionProvider.notifier).showPage(page);
    }
  }
}

bool _sounding(RecitationStatus status) =>
    status == RecitationStatus.playing || status == RecitationStatus.loading;

/// The surah whose opening basmala is being recited now, or null. A paused or
/// failed recitation draws nothing. Al-Fatiha's basmala is its first ayah and
/// is drawn as that ayah.
final recitedBasmalaProvider = Provider<int?>((ref) {
  final surah = ref.watch(
    recitationControllerProvider.select(
      (s) => _sounding(s.status) ? s.basmalaSurah : null,
    ),
  );
  return surah == null || surah == 1 ? null : surah;
});

/// The ayah to draw as the one being recited: the one playing or loading now,
/// and none while its surah's basmala is, which is drawn on its own. A paused
/// recitation's ayah gives way to one arrived at ([pausedAyahProvider]).
final recitedAyahProvider = Provider<AyahRef?>((ref) {
  final status = ref.watch(
    recitationControllerProvider.select((s) => s.status),
  );
  if (!_sounding(status) || ref.watch(recitedBasmalaProvider) != null) {
    return null;
  }
  return ref.watch(currentAyahProvider);
});

/// The ayah a paused recitation stopped on. The reader draws it only where
/// nothing else is highlighted, so it never covers the ayah arrived at.
final pausedAyahProvider = Provider<AyahRef?>((ref) {
  final paused = ref.watch(
    recitationControllerProvider.select(
      (s) => s.status == RecitationStatus.paused,
    ),
  );
  return paused ? ref.watch(currentAyahProvider) : null;
});

/// The Mushaf page of the ayah being recited (playing, paused or loading), or
/// null when none is. A lesson has none: the Mushaf stays where the person
/// reads.
final recitedPageProvider = Provider<int?>((ref) {
  final ayah = ref.watch(currentAyahProvider);
  final lesson = ref.watch(
    recitationControllerProvider.select((state) => state.queue.lesson),
  );
  if (ayah == null || lesson) return null;
  final metadata = ref.watch(quranMetadataProvider).value;
  if (metadata == null) return null;
  final edition = ref.watch(printedEditionProvider);
  final texts = edition.matchesAppText
      ? null
      : ref.watch(editionTextsProvider(edition)).value;
  return texts?.pageOf(ayah) ?? metadata.pageOf(ayah.surah, ayah.ayah);
});

/// Whether [target] is on the page [shown], or on the one facing it in a
/// [spread], where an odd page and the even one after it are seen together.
bool pageInView({
  required int shown,
  required int target,
  required bool spread,
}) => spread ? (target - 1) ~/ 2 == (shown - 1) ~/ 2 : target == shown;

/// The page the reader should show so that the ayah being recited stays in
/// view, or null to stay where it is: when it is in view already, when the
/// person is [detached] from the recitation, or when they are [choosing]
/// ayahs.
int? recitationFollowPage({
  required int shown,
  required int target,
  required bool spread,
  required bool detached,
  bool choosing = false,
}) {
  if (pageInView(shown: shown, target: target, spread: spread)) return null;
  if (detached || choosing) return null;
  return target;
}
