import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/assets/app_assets.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/sharing/sharer.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/app_split_icon.dart';
import '../../mushaf/domain/mushaf_edition.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/domain/ayah_texts.dart';
import '../../recitation/data/reciters_catalogue.dart';
import '../../settings/application/digits_provider.dart';
import '../application/ayah_video_providers.dart';
import '../application/video_editor.dart';
import '../application/video_maker.dart';
import '../application/video_parts.dart';
import '../data/video_exporter.dart';
import '../domain/own_clip.dart';
import '../domain/video_schedule.dart';
import '../domain/video_shape.dart';
import '../domain/made_video.dart';
import '../domain/ayah_video.dart';
import '../domain/mushaf_video.dart';
import '../domain/video_sound.dart';
import '../domain/video_timeline.dart';
import 'video_mushaf.dart';
import 'video_parts_sheet.dart';
import 'video_pictures.dart';
import 'video_art.dart';
import 'video_ayahs_tab.dart';
import 'video_background_tab.dart';
import 'video_framed.dart' as frame;
import 'video_preview.dart';
import 'video_sound_tab.dart';
import 'video_style_tab.dart';
import 'video_timeline_tab.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../domain/video_view.dart';
import 'video_viewer_page.dart';
import 'video_words.dart';
import 'video_writing_tab.dart';

enum _Tab { ayahs, background, timeline, sound, style, writing }

/// Puts a video of recited ayahs together: it opens ready to share, with the
/// preview above and what can be changed under it.
class AyahVideoPage extends ConsumerStatefulWidget {
  /// Creates the page.
  const AyahVideoPage({super.key, required this.start});

  /// What it opens on.
  final VideoStart start;

  @override
  ConsumerState<AyahVideoPage> createState() => _AyahVideoPageState();
}

class _AyahVideoPageState extends ConsumerState<AyahVideoPage> {
  _Tab _tab = _Tab.background;

  /// Which written text is being changed.
  int _text = 0;
  final VideoPlayhead _playhead = VideoPlayhead();
  VideoArt? _art;
  Object? _artOf;

  @override
  void dispose() {
    // What waits to be kept is written as the screen goes.
    _saving?.cancel();
    // Without a picture: nothing is read from a screen on its way out.
    if ((_draft, _unsaved) case (final id?, (final drafts, final design))) {
      unawaited(drafts.keep(id, design));
    }
    _art?.dispose();
    _playhead.dispose();
    super.dispose();
  }

  /// The drawing of [design], kept while nothing drawn changes.
  VideoArt _draw(
    AyahVideoDesign design,
    VideoTimeline timeline,
    AyahTexts texts,
    MushafPages? pages,
  ) {
    final l10n = context.l10n;
    final caption = (
      title: videoRangeText(context, ref, texts.metadata, design.range),
      reciter: design.showReciter
          ? RecitersCatalogue.byId(design.reciterId)?.name(l10n.localeName)
          : null,
      ownText: design.ownText,
      app: l10n.appTitle,
    );
    final family = Theme.of(context).textTheme.bodyMedium?.fontFamily;
    final of = (
      timeline,
      texts.fontFamily,
      caption,
      design.ink,
      design.textScale,
      design.shade,
      design.seenFraming,
      design.wordsPlace,
      family,
      design.scene is MushafScene ? design.scene : null,
      pages,
    );
    // The person's pictures put over it, as they are read.
    final pictures = <String, ui.Image>{
      for (final path in [for (final text in design.texts) ?text.picture])
        path: ?ref.watch(videoPictureProvider(path)).value,
    };
    // What is written over it changes without the ayahs being laid out again.
    if (_artOf == of) return _art!..write(design.texts, pictures);
    // The preview still paints the last one until this frame ends.
    final last = _art;
    if (last != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => last.dispose());
    }
    _artOf = of;
    final mushaf = switch (design.scene) {
      final MushafScene scene => _mushaf(scene, design, timeline, texts, pages),
      _ => null,
    };
    return _art = VideoArt(
      mushaf: mushaf,
      timeline: timeline,
      fontFamily: texts.fontFamily,
      caption: caption,
      ink: design.ink,
      textScale: design.textScale,
      shade: design.shade,
      place: design.wordsPlace,
      captionFamily: family,
      framing: design.seenFraming,
      texts: design.texts,
      pictures: pictures,
    );
  }

  /// What a Mushaf video draws; paper alone until its [pages] are read.
  VideoMushaf _mushaf(
    MushafScene scene,
    AyahVideoDesign design,
    VideoTimeline timeline,
    AyahTexts texts,
    MushafPages? pages,
  ) {
    final l10n = context.l10n;
    final digits = ref.read(displayDigitsFormatterProvider);
    final metadata = texts.metadata;
    return (
      scene: scene,
      sheets: pages?.sheets ?? const {},
      margins: {
        for (final MapEntry(key: number, value: sheet)
            in (pages?.sheets ?? const <int, MushafSheet>{}).entries)
          number: (
            surah: l10n.surahTitle(
              metadata
                  .surah(sheet.page.layout.regions.first.ref.surah)
                  .nameIn(l10n.localeName),
            ),
            juz: l10n.juzTitle(digits('${metadata.juzOfPage(number).number}')),
            number: digits('$number'),
          ),
      },
      spans: pages == null
          ? const []
          : pageSpans(
              ayahSpans(timeline, [...AyahOrder.of(texts).refs(design.range)]),
              pages.places,
            ),
    );
  }

  /// What the phone lays behind the words: [film] of the app's background, or
  /// the person's clips.
  List<SceneClip> _scenes(VideoScene scene, String film, int totalMs) =>
      switch (scene) {
        // The paper, all along; the page is laid over it.
        MushafScene() => [
          (
            path: film,
            isImage: true,
            startMs: 0,
            endMs: totalMs,
            view: const VideoView(),
            speed: 1,
          ),
        ],
        OfferedScene(:final view) => [
          (
            path: film,
            isImage: false,
            startMs: 0,
            endMs: 0,
            view: view,
            speed: 1,
          ),
        ],
        OwnScene(:final clips) => [
          for (final clip in clips)
            (
              path: clip.path,
              isImage: clip.isImage,
              startMs: clip.isCut ? clip.startMs : 0,
              endMs: clip.isImage
                  // The only picture stays all along.
                  ? (clips.length == 1 ? totalMs : clip.ms)
                  : (clip.isCut ? clip.endMs : 0),
              view: clip.view,
              speed: clip.speed,
            ),
        ],
      };

  /// The video each design was made into here: a design with the person's own
  /// clips is kept with their copies, so it no longer equals what made it.
  final Map<AyahVideoDesign, String> _madeFrom = {};

  /// The draft this screen's changes are kept in; none until the first.
  late String? _draft =
      widget.start.madeId != null && isDraftId(widget.start.madeId!)
      ? widget.start.madeId
      : null;
  Timer? _saving;
  (VideoDrafts, AyahVideoDesign)? _unsaved;

  /// Keeps [design] once the changes pause.
  void _keep(AyahVideoDesign design) {
    final drafts = ref.read(videoDraftsProvider.notifier);
    final id = _draft ??= 'draft-${DateTime.now().microsecondsSinceEpoch}';
    _unsaved = (drafts, design);
    _saving?.cancel();
    _saving = Timer(AppTokens.draftPause, () => _write(id));
  }

  Future<void> _write(String id) async {
    final unsaved = _unsaved;
    if (unsaved == null) return;
    _unsaved = null;
    final (drafts, design) = unsaved;
    try {
      Uint8List? still;
      // Its picture, while there is one to take.
      if (mounted && _art != null) {
        final own = _art!.copy();
        try {
          still = await _ArtPictures(
            own,
            design.scene,
            ref.read(videoExporterProvider).filmFrame,
          ).cover();
        } finally {
          own.dispose();
        }
      }
      await drafts.keep(id, design, still: still);
    } on Object catch (error, stack) {
      AppLogger.recovered(error, stack, 'A draft could not be kept');
    }
  }

  /// Whether the preview has the whole screen. It is the same preview there,
  /// and goes on playing.
  bool _full = false;
  final GlobalKey _preview = GlobalKey();

  /// Asks how long each part may be, then makes the parts and shares them,
  /// or saves them to the phone.
  Future<void> _split({
    required AyahVideoDesign design,
    required VideoArt art,
    required String background,
    required List<NatureSound> sounds,
  }) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final sharer = ref.read(sharerProvider);
    final exporter = ref.read(videoExporterProvider);
    final asked = await showVideoPartsSheet(context, art.timeline);
    if (asked == null || !mounted) return;
    final own = art.copy();
    try {
      final made = await ref
          .read(videoMakerProvider.notifier)
          .split(
            design: design,
            timeline: own.timeline,
            pictures: _ArtPictures(own, design.scene, exporter.filmFrame),
            scenes: _scenes(design.scene, background, own.timeline.totalMs),
            sounds: sounds,
            parts: asked.parts,
          );
      if (made == null) return;
      if (!asked.save) {
        await sharer.shareVideos(made);
        return;
      }
      // Told apart by when they were made, and by their place.
      final at = DateTime.now().millisecondsSinceEpoch;
      // Where they all went; none once the person stops.
      SavedPlace? place = SavedPlace.downloads;
      for (final (i, path) in made.indexed) {
        final went = await exporter.saveToPhone(
          path,
          '${AppConfig.name} $at-${i + 1}.mp4',
        );
        if (went == null) {
          place = null;
          break;
        }
        if (went == SavedPlace.phone) place = SavedPlace.phone;
      }
      if (place != null) {
        messenger?.showSnackBar(AppSnackBar(videoSavedWords(l10n, place)));
      }
    } on Object catch (error, stack) {
      AppLogger.recovered(error, stack, 'ayah video parts');
      messenger?.showSnackBar(AppSnackBar(l10n.videoMakeFailed));
    } finally {
      own.dispose();
    }
  }

  /// Makes [design] into a video, or finds it made already, and shares it, or
  /// saves it to the phone when [save].
  Future<void> _share({
    required AyahVideoDesign design,
    required VideoArt art,
    required String background,
    required List<NatureSound> sounds,
    bool save = false,
  }) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final sharer = ref.read(sharerProvider);
    final frame = ref.read(videoExporterProvider).filmFrame;
    // The screen may draw another while this one is being made.
    final own = art.copy();
    try {
      // The same video again is the one already made.
      final all = await ref.read(madeVideosProvider.future);
      final made =
          all
              .where(
                (video) =>
                    video.design == design || video.id == _madeFrom[design],
              )
              .firstOrNull ??
          await ref
              .read(videoMakerProvider.notifier)
              .make(
                design: design,
                timeline: own.timeline,
                pictures: _ArtPictures(own, design.scene, frame),
                scenes: _scenes(design.scene, background, own.timeline.totalMs),
                sounds: sounds,
              );
      if (made == null) return;
      _madeFrom[design] = made.id;
      // Made now: it is a video, no longer a draft.
      if (_draft case final id?) {
        _saving?.cancel();
        _unsaved = null;
        _draft = null;
        if (mounted) {
          await ref.read(videoDraftsProvider.notifier).delete(id);
        }
      }
      if (!save) {
        await sharer.shareVideo(made.path);
      } else if (mounted) {
        await saveVideoToPhone(context, ref, made);
      }
    } on Object catch (error, stack) {
      AppLogger.recovered(error, stack, 'ayah video');
      messenger?.showSnackBar(AppSnackBar(l10n.videoMakeFailed));
    } finally {
      own.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    // What the person changes is kept, made or not.
    ref.listen(videoEditorProvider(widget.start), (before, now) {
      final (was, design) = (before?.value, now.value);
      if (was != null && design != null && was != design) _keep(design);
    });
    final design = ref.watch(videoEditorProvider(widget.start)).value;
    if (design == null) {
      return AppPageScaffold(
        title: l10n.videoTitle,
        loading: true,
        body: const SizedBox.expand(),
      );
    }
    final texts = ref
        .watch(editionTextsProvider(MushafEditions.byId(design.editionId)!))
        .value;
    final speech = VideoSpeech(
      editionId: design.editionId,
      reciterId: design.reciterId,
      range: design.range,
      firstWord: design.firstWord,
      lastWord: design.lastWord,
    );
    final soFar = ref.watch(videoSoFarProvider(speech));
    final mushaf = switch (design.scene) {
      MushafScene(:final paper) => ref.watch(
        videoMushafProvider((
          editionId: design.editionId,
          range: design.range,
          paper: paper,
        )),
      ),
      _ => null,
    };
    final art = texts != null && soFar.timeline != null
        ? _draw(design, soFar.timeline!, texts, mushaf?.value)
        : null;
    final voiceWhole = soFar.of > 0 && soFar.got == soFar.of;
    final film = switch (design.scene) {
      OfferedScene(:final id) => ref.watch(backgroundFilmProvider(id)),
      // The person's clips are already on the phone.
      OwnScene() => const AsyncData(''),
      // What is behind the page is its paper, made with the pages read.
      MushafScene() => mushaf!.whenData((pages) => pages.paper),
    };
    // Null while one of them is still being unpacked.
    final sounds = ref.watch(natureSoundsProvider(design));
    final making = ref.watch(videoMakerProvider);
    final voiceFailed = soFar.failed;
    final filmFailed = film.hasError && !film.isLoading;
    final ready =
        art != null &&
        voiceWhole &&
        film.hasValue &&
        !film.isLoading &&
        sounds != null &&
        // A video is not made without a picture that is still being read.
        design.texts.every(
          (text) =>
              text.picture == null ||
              !ref.watch(videoPictureProvider(text.picture!)).isLoading,
        );
    // By ayahs where there are several, else by what of the recording came.
    final loaded = soFar.got > 0 && soFar.of > 1
        ? soFar.got / soFar.of
        : ref.watch(videoFetchedProvider);

    final preview = VideoPreview(
      key: _preview,
      scene: design.scene,
      // A background still downloading plays from where it is kept.
      film: switch (design.scene) {
        OwnScene() || MushafScene() => null,
        OfferedScene(:final id) =>
          film.hasValue && !film.isLoading
              ? film.value
              : ref.watch(backgroundAddressProvider(id)),
      },
      art: art,
      sounds: sounds ?? const [],
      filmGain: VideoSound.filmGainOf(design.filmSound, design.sounds),
      waiting: !voiceWhole && !voiceFailed || film.isLoading,
      more: !voiceWhole,
      loaded: loaded,
      making: making != null,
      framing: design.seenFraming,
      onView: (clip, view) => ref
          .read(videoEditorProvider(widget.start).notifier)
          .change((d) => d.copyWith(scene: d.scene.viewed(clip, view))),
      onText: (index, text) => ref
          .read(videoEditorProvider(widget.start).notifier)
          .change(
            (d) => index < d.texts.length
                ? d.copyWith(texts: [...d.texts]..[index] = text)
                : d,
          ),
      onTextTap: (index) => setState(() {
        _full = false;
        _tab = _Tab.writing;
        _text = index;
      }),
      full: _full,
      onFull: () => setState(() => _full = !_full),
      playhead: _playhead,
    );
    final start = widget.start;
    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSegmentedControl<_Tab>(
          segments: {
            _Tab.ayahs: l10n.videoTabAyahs,
            _Tab.background: l10n.videoTabBackground,
            _Tab.timeline: l10n.videoTabTimeline,
            _Tab.sound: l10n.videoTabSound,
            _Tab.style: l10n.videoTabStyle,
            _Tab.writing: l10n.videoTabWriting,
          },
          value: _tab,
          onChanged: (tab) => setState(() => _tab = tab),
        ),
        Expanded(
          child: SingleChildScrollView(
            key: ValueKey(_tab),
            padding: const EdgeInsetsDirectional.symmetric(
              vertical: AppTokens.spaceMedium,
            ),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: switch (_tab) {
              _Tab.ayahs => VideoAyahsTab(start: start, design: design),
              _Tab.background => VideoBackgroundTab(
                start: start,
                design: design,
              ),
              _Tab.timeline => VideoTimelineTab(
                start: start,
                design: design,
                timeline: voiceWhole ? art?.timeline : null,
                playhead: _playhead,
                onText: (index) => setState(() {
                  _tab = _Tab.writing;
                  if (index != null) _text = index;
                }),
              ),
              _Tab.sound => VideoSoundTab(start: start, design: design),
              _Tab.style => VideoStyleTab(start: start, design: design),
              _Tab.writing => VideoWritingTab(
                start: start,
                design: design,
                selected: _text,
                onSelected: (text) => setState(() => _text = text),
              ),
            },
          ),
        ),
      ],
    );
    final length = art == null || !voiceWhole
        ? null
        : Duration(milliseconds: art.timeline.totalMs);
    final foot = making != null
        ? _Making(progress: making, digits: digits)
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppTokens.spaceSmall,
            children: [
              if (voiceFailed || filmFailed)
                AppNotice(
                  voiceFailed
                      ? l10n.videoVoiceFailed
                      : design.scene is MushafScene
                      ? l10n.videoMushafFailed
                      : l10n.videoBackgroundFailed,
                  error: true,
                  // Only an important notice shows what can be done.
                  important: true,
                  action: TextButton(
                    onPressed: () => ref
                      ..invalidate(recitedAyahProvider)
                      ..invalidate(backgroundFilmProvider)
                      ..invalidate(videoMushafProvider),
                    child: Text(l10n.retry),
                  ),
                )
              else if (length != null && length > const Duration(minutes: 1))
                Text(
                  l10n.videoLong,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              Row(
                spacing: AppTokens.spaceSmall,
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      key: const ValueKey('videoShare'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(
                          AppTokens.playButton,
                        ),
                      ),
                      onPressed: ready
                          ? () => _share(
                              design: design,
                              art: art,
                              background: film.value!,
                              sounds: sounds,
                            )
                          : null,
                      icon: const Icon(Icons.ios_share_outlined),
                      label: Text(
                        length == null
                            ? l10n.videoShareWaiting
                            : l10n.videoShare(videoClock(ref, length)),
                      ),
                    ),
                  ),
                  // Too long for a status or a short: sent in parts.
                  if (ready &&
                      art.timeline.totalMs > videoPartSeconds.first * 1000)
                    IconButton.filledTonal(
                      key: const ValueKey('videoSplit'),
                      tooltip: l10n.videoSplit,
                      constraints: const BoxConstraints(
                        minWidth: AppTokens.playButton,
                        minHeight: AppTokens.playButton,
                      ),
                      onPressed: () => _split(
                        design: design,
                        art: art,
                        background: film.value!,
                        sounds: sounds,
                      ),
                      icon: const AppSplitIcon(),
                    ),
                  IconButton.filledTonal(
                    key: const ValueKey('videoSaveNew'),
                    tooltip: l10n.videoSaveToPhone,
                    constraints: const BoxConstraints(
                      minWidth: AppTokens.playButton,
                      minHeight: AppTokens.playButton,
                    ),
                    onPressed: ready
                        ? () => _share(
                            design: design,
                            art: art,
                            background: film.value!,
                            sounds: sounds,
                            save: true,
                          )
                        : null,
                    icon: const Icon(Icons.download_outlined),
                  ),
                ],
              ),
            ],
          );
    if (_full) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) setState(() => _full = false);
        },
        child: Scaffold(
          backgroundColor: AppPalette.videoShade,
          body: SafeArea(child: preview),
        ),
      );
    }
    final change = making == null
        ? controls
        : ExcludeFocus(
            child: IgnorePointer(
              child: Opacity(opacity: AppTokens.inertOpacity, child: controls),
            ),
          );
    return AppPageScaffold(
      title: l10n.videoTitle,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppTokens.gutterCompact,
            vertical: AppTokens.spaceSmall,
          ),
          child: LayoutBuilder(
            builder: (context, room) {
              final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
              // Beside each other where there is no room for one over the
              // other: a tablet, or a phone on its side.
              if (room.maxWidth > room.maxHeight && !typing ||
                  room.maxWidth >= AppTokens.readingMaxWidth) {
                return Row(
                  spacing: AppTokens.gutterWide,
                  children: [
                    Expanded(flex: 2, child: preview),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppTokens.spaceSmall,
                        children: [
                          Expanded(child: change),
                          foot,
                        ],
                      ),
                    ),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppTokens.spaceSmall,
                children: [
                  // Kept in the tree while typing, so its film goes on.
                  SizedBox(
                    height: room.maxHeight * (typing ? .3 : .46),
                    child: preview,
                  ),
                  Expanded(child: change),
                  foot,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// How far the video has come, and a way to stop it.
class _Making extends ConsumerWidget {
  const _Making({required this.progress, required this.digits});

  final double progress;
  final String Function(String) digits;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTokens.spaceSmall,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.videoMaking(digits('${(progress * 100).round()}')),
                style: theme.textTheme.titleSmall,
              ),
            ),
            TextButton(
              key: const ValueKey('videoStop'),
              onPressed: () => ref.read(videoMakerProvider.notifier).cancel(),
              child: Text(l10n.videoStop),
            ),
          ],
        ),
        LinearProgressIndicator(
          value: progress,
          borderRadius: BorderRadius.circular(AppTokens.radiusBadge),
        ),
        Text(
          l10n.videoMakingHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// The drawing as the pictures the phone makes the film of.
class _ArtPictures implements VideoPictures {
  const _ArtPictures(this.art, this.scene, this.filmFrame);

  final Future<Uint8List?> Function(String path, int ms, {int? side}) filmFrame;

  final VideoArt art;
  final VideoScene scene;

  @override
  int? get borderColour => art.framing.cut
      ? AppPalette.videoShade.toARGB32()
      : frame.borderColour(art.framing.border, art.framing.colour)?.toARGB32();

  @override
  Future<Uint8List> stillImage() => art.stillImage();

  @override
  Future<
    ({
      List<Uint8List> pictures,
      List<({int? picture, int? colour, LayerTime time, bool above})> layers,
    })
  >
  layers() async {
    final pictures = <Uint8List>[];
    final layers =
        <({int? picture, int? colour, LayerTime time, bool above})>[];
    await for (final page in art.mushafLayers()) {
      layers.add((
        picture: pictures.length,
        colour: null,
        time: page.time,
        above: false,
      ));
      pictures.add(page.png);
    }
    if (scene case OwnScene(:final clips)) {
      // Each clip's last picture is drawn once, however often it goes.
      final drawn = <int, int?>{};
      for (final change in clipChanges(
        clips,
        clipSlots(clips, art.timeline.totalMs),
      )) {
        final colour = switch (change.kind) {
          VideoTransition.black => AppPalette.videoShade.toARGB32(),
          VideoTransition.white => AppPalette.videoInk.toARGB32(),
          _ => null,
        };
        int? picture;
        if (colour == null) {
          if (!drawn.containsKey(change.from)) {
            final last = await _last(clips[change.from]);
            drawn[change.from] = last == null ? null : pictures.length;
            if (last != null) {
              pictures.add(
                await art.behindImage(last, clips[change.from].view),
              );
              last.dispose();
            }
          }
          picture = drawn[change.from];
          // One that cannot be drawn gives way at once.
          if (picture == null) continue;
        }
        layers.add((
          picture: picture,
          colour: colour,
          time: change.time,
          above: false,
        ));
      }
    }
    for (final (i, text) in art.written.value.indexed) {
      if (!text.timed && text.picture == null) continue;
      final time = art.timeOf(text);
      if (time.endMs <= time.startMs) continue;
      final drawn = await art.textImage(i);
      if (drawn == null) continue;
      layers.add((
        picture: pictures.length,
        colour: null,
        time: time,
        above: true,
      ));
      pictures.add(drawn);
    }
    return (pictures: pictures, layers: layers);
  }

  /// [clip] as it is when it is left; null when it cannot be read.
  Future<ui.Image?> _last(OwnClip clip) async {
    try {
      final side = art.framing.shape.height;
      final buffer = clip.isImage
          ? await ui.ImmutableBuffer.fromFilePath(clip.path)
          : switch (await filmFrame(
              clip.path,
              math.max(clip.startMs, clip.endMs - 100),
              side: side,
            )) {
              final Uint8List jpeg => await ui.ImmutableBuffer.fromUint8List(
                jpeg,
              ),
              null => null,
            };
      if (buffer == null) return null;
      // No larger than the video needs, however large the photograph.
      final codec = await ui.instantiateImageCodecWithSize(
        buffer,
        getTargetSize: (width, height) {
          final longer = math.max(width, height);
          if (longer <= side * 2) return const ui.TargetImageSize();
          return width > height
              ? ui.TargetImageSize(width: side * 2)
              : ui.TargetImageSize(height: side * 2);
        },
      );
      final frame = await codec.getNextFrame();
      codec.dispose();
      return frame.image;
    } on Object catch (error, stack) {
      AppLogger.recovered(error, stack, 'A clip could not be drawn');
      return null;
    }
  }

  @override
  Stream<
    ({Uint8List png, double left, double top, double endMs, Float64List cells})
  >
  lineImages() => art.lineImages();

  @override
  Future<Uint8List> cover() async {
    final behind = await _behind();
    final cover = await art.coverImage(behind, scene.viewOf(0));
    behind?.dispose();
    return cover;
  }

  Future<ui.Image?> _behind() async {
    try {
      final buffer = switch (scene) {
        OfferedScene(:final id) => await ui.ImmutableBuffer.fromAsset(
          AppAssets.videoStill(id),
        ),
        OwnScene(clips: [final first, ...]) when first.isImage =>
          await ui.ImmutableBuffer.fromFilePath(first.path),
        OwnScene(clips: [final first, ...]) => switch (await filmFrame(
          first.path,
          first.startMs,
        )) {
          final Uint8List jpeg => await ui.ImmutableBuffer.fromUint8List(jpeg),
          null => null,
        },
        OwnScene() || MushafScene() => null,
      };
      if (buffer == null) return null;
      final codec = await ui.instantiateImageCodecFromBuffer(
        buffer,
        targetHeight: 640,
      );
      final frame = await codec.getNextFrame();
      codec.dispose();
      return frame.image;
    } on Object {
      // A cover without its background is still a cover.
      return null;
    }
  }
}
