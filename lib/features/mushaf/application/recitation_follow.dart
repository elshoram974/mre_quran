import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../recitation/application/recitation_controller.dart';
import 'svg_page_providers.dart';

/// Whether the person has turned or jumped a page by hand while a recitation
/// goes on, so the reader stops turning pages by itself. It lasts until the
/// person asks to follow again, the recited ayah comes onto the page they are
/// on, or the recitation stops.
final readerDetachedProvider = NotifierProvider<ReaderDetachedNotifier, bool>(
  ReaderDetachedNotifier.new,
);

/// Owns whether the reader has been detached from the recitation.
class ReaderDetachedNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.listen(recitationControllerProvider.select((s) => s.isActive), (
      _,
      active,
    ) {
      if (!active) state = false;
    });
    return false;
  }

  /// Says the person turned a page by hand. It matters only while a
  /// recitation is going on.
  void turnedByHand() {
    if (ref.read(recitationControllerProvider).isActive) state = true;
  }

  /// Goes back to following the recitation.
  void follow() => state = false;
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
/// or failed recitation draws nothing, so it never covers the ayah the person
/// arrived at.
final recitedAyahProvider = Provider<AyahRef?>((ref) {
  final status = ref.watch(
    recitationControllerProvider.select((s) => s.status),
  );
  if (!_sounding(status) || ref.watch(recitedBasmalaProvider) != null) {
    return null;
  }
  return ref.watch(currentAyahProvider);
});

/// The Mushaf page of the ayah being recited (playing, paused or loading), or
/// null when none is.
final recitedPageProvider = Provider<int?>((ref) {
  final ayah = ref.watch(currentAyahProvider);
  if (ayah == null) return null;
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
