import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../mushaf/domain/mushaf_edition.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/application/quran_text_providers.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../../recitation/application/recitation_providers.dart';
import '../../recitation/domain/qiraa.dart';
import '../domain/ayah_suggestion.dart';
import '../domain/ayah_video.dart';
import '../domain/made_video.dart';
import '../domain/video_background.dart';
import 'ayah_video_providers.dart';
import 'video_matches.dart';

/// What the editor opens on: ayahs of a Mushaf, recited by [reciterId] when
/// one is being listened to, or a video made before ([madeId]).
typedef VideoStart = ({
  String editionId,
  AyahRange range,
  String? madeId,
  String? reciterId,
});

/// The most ayahs in one video: enough for a surah such as Ya-Sin or
/// Al-Kahf to be given whole.
const int videoAyahLimit = 120;

/// The Hafs ayahs of [range] of an edition.
final videoHafsAyahsProvider = FutureProvider.autoDispose
    .family<List<AyahRef>, ({String editionId, AyahRange range})>((
      ref,
      key,
    ) async {
      // All asked for before the first wait: whoever wanted this may be gone
      // by the end of it.
      final (texts, map) = await (
        ref.watch(
          editionTextsProvider(MushafEditions.byId(key.editionId)!).future,
        ),
        ref.watch(videoClipMapProvider(key.editionId).future),
      ).wait;
      return [
        for (final ayah in AyahOrder.of(texts!).refs(key.range))
          ...map.hafsOf(ayah),
      ];
    });

/// The backgrounds that suit the ayahs of [range] of an edition.
final videoMatchesProvider = FutureProvider.autoDispose
    .family<List<VideoBackground>, ({String editionId, AyahRange range})>((
      ref,
      key,
    ) async {
      final (all, ayahs, text) = await (
        ref.watch(videoBackgroundsProvider.future),
        ref.watch(videoHafsAyahsProvider(key).future),
        ref.watch(quranTextProvider.future),
      ).wait;
      return matchingBackgrounds(
        all,
        ayahs: ayahs,
        clean: [for (final ayah in ayahs) text.clean(ayah)].join(' '),
      );
    });

/// What a video about to be opened is to show behind it, as chosen before it
/// opened (a background from the storage page, or the Mushaf's page); null for
/// the background that suits its ayahs.
final nextVideoSceneProvider = NotifierProvider<NextVideoScene, VideoScene?>(
  NextVideoScene.new,
);

/// Holds [nextVideoSceneProvider].
class NextVideoScene extends Notifier<VideoScene?> {
  @override
  VideoScene? build() => null;

  /// Sets it, or clears it with null.
  void pick(VideoScene? scene) => state = scene;
}

/// The video being put together on the screen that opened on a [VideoStart].
final videoEditorProvider = AsyncNotifierProvider.autoDispose
    .family<VideoEditor, AyahVideoDesign, VideoStart>(VideoEditor.new);

/// Holds the design and changes it.
class VideoEditor extends AsyncNotifier<AyahVideoDesign> {
  /// Creates the editor of [start].
  VideoEditor(this.start);

  /// What it opens on.
  final VideoStart start;

  @override
  Future<AyahVideoDesign> build() async {
    if (start.madeId case final id? when isDraftId(id)) {
      final drafts = await ref.read(madeVideosStoreProvider).drafts();
      final draft = drafts.where((draft) => draft.id == id).firstOrNull;
      if (draft != null) return draft.design;
    } else if (start.madeId case final id?) {
      final made = await ref.read(madeVideosStoreProvider).all();
      final video = made.where((video) => video.id == id).firstOrNull;
      if (video != null) return video.design;
    }
    final key = (editionId: start.editionId, range: start.range);
    // Listened to, not watched: a download must not put the design back.
    final matching = ref.listen(videoMatchesProvider(key).future, (_, _) {});
    final (all, here, matches) = await (
      ref.read(videoBackgroundsProvider.future),
      ref.read(downloadedBackgroundsProvider.future),
      matching.read(),
    ).wait;
    final qiraa = Qiraa.forEdition(start.editionId) ?? Qiraa.hafs;
    return AyahVideoDesign(
      editionId: start.editionId,
      range: start.range,
      reciterId: start.reciterId ?? ref.read(reciterOfQiraaProvider(qiraa)).id,
      scene:
          ref.read(nextVideoSceneProvider) ??
          OfferedScene(
            openingBackground(all, matches: matches, here: here.ids).id,
          ),
    );
  }

  /// Puts one of the app's backgrounds back, when the person has taken all of
  /// their own out.
  Future<void> useOffered() async {
    final key = (editionId: start.editionId, range: start.range);
    final (all, here, matches) = await (
      ref.read(videoBackgroundsProvider.future),
      ref.read(downloadedBackgroundsProvider.future),
      ref.read(videoMatchesProvider(key).future),
    ).wait;
    if (!ref.mounted) return;
    final id = openingBackground(all, matches: matches, here: here.ids).id;
    change((design) => overScene(design, OfferedScene(id), all));
  }

  /// What the design was before each of the last changes.
  final List<AyahVideoDesign> _past = [];
  DateTime? _changed;

  /// Changes closer together than this, as a slider makes them, are undone as
  /// one.
  static const Duration _oneChange = Duration(milliseconds: 600);
  static const int _most = 50;

  /// Changes the design to what [change] makes of it.
  void change(AyahVideoDesign Function(AyahVideoDesign design) change) {
    final now = state.value;
    if (now == null) return;
    final next = change(now);
    if (next == now) return;
    final at = DateTime.now();
    final last = _changed;
    // A clock put back reads as long ago.
    if (last == null || at.difference(last).abs() > _oneChange) {
      _past.add(now);
      if (_past.length > _most) _past.removeAt(0);
    }
    _changed = at;
    state = AsyncData(next);
  }

  /// Whether there is a change to take back.
  bool get canUndo => _past.isNotEmpty;

  /// Takes the last change back.
  void undo() {
    if (_past.isEmpty) return;
    _changed = null;
    state = AsyncData(_past.removeLast());
  }

  /// Puts the same ayahs in the reading of [editionId], whose reciters are
  /// others and whose ayahs may be counted otherwise.
  Future<void> read(String editionId) async {
    final now = state.value;
    if (now == null || now.editionId == editionId) return;
    final from = await ref.read(videoClipMapProvider(now.editionId).future);
    final to = await ref.read(videoClipMapProvider(editionId).future);
    if (!ref.mounted) return;
    AyahRef same(AyahRef hafs) => to.editionOf(hafs) ?? hafs;
    final qiraa = Qiraa.forEdition(editionId) ?? Qiraa.hafs;
    change(
      (design) => design.copyWith(
        editionId: editionId,
        range: AyahRange(
          same(from.hafsOf(now.range.start).first),
          same(from.hafsOf(now.range.end).last),
        ),
        reciterId: ref.read(reciterOfQiraaProvider(qiraa)).id,
      ),
    );
  }

  /// Takes the ayahs and the voice of [suggestion], which is of Hafs.
  void suggest(AyahSuggestion suggestion) => change(
    (design) => design.copyWith(
      editionId: MushafEditions.hafs.id,
      range: AyahRange(
        AyahRef(suggestion.surah, suggestion.first),
        AyahRef(suggestion.surah, suggestion.last),
      ),
      reciterId: suggestion.reciterId,
    ),
  );
}
