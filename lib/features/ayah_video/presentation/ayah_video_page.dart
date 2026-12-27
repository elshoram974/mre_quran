import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/assets/app_assets.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/sharing/sharer.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../mushaf/domain/mushaf_edition.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/domain/ayah_texts.dart';
import '../../recitation/data/reciters_catalogue.dart';
import '../../settings/application/digits_provider.dart';
import '../application/ayah_video_providers.dart';
import '../application/video_editor.dart';
import '../application/video_maker.dart';
import '../domain/ayah_video.dart';
import '../domain/video_timeline.dart';
import 'video_art.dart';
import 'video_ayahs_tab.dart';
import 'video_background_tab.dart';
import 'video_preview.dart';
import 'video_sound_tab.dart';
import 'video_style_tab.dart';
import 'video_words.dart';

enum _Tab { ayahs, background, sound, style }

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
  _Tab _tab = _Tab.ayahs;
  VideoArt? _art;
  Object? _artOf;

  @override
  void dispose() {
    _art?.dispose();
    super.dispose();
  }

  /// The drawing of [design], kept while nothing drawn changes.
  VideoArt _draw(
    AyahVideoDesign design,
    VideoTimeline timeline,
    AyahTexts texts,
  ) {
    final l10n = context.l10n;
    final caption = (
      title: videoRangeText(context, ref, texts.metadata, design.range),
      reciter: design.showReciter
          ? RecitersCatalogue.byId(design.reciterId)?.name(l10n.localeName)
          : null,
      ownText: design.ownText,
      app: design.showApp ? l10n.appTitle : null,
    );
    final family = Theme.of(context).textTheme.bodyMedium?.fontFamily;
    final of = (
      timeline,
      texts.fontFamily,
      caption,
      design.ink,
      design.textScale,
      design.shade,
      family,
    );
    if (_artOf == of) return _art!;
    // The preview still paints the last one until this frame ends.
    final last = _art;
    if (last != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => last.dispose());
    }
    _artOf = of;
    return _art = VideoArt(
      timeline: timeline,
      fontFamily: texts.fontFamily,
      caption: caption,
      ink: design.ink,
      textScale: design.textScale,
      shade: design.shade,
      captionFamily: family,
    );
  }

  Future<void> _share({
    required AyahVideoDesign design,
    required VideoArt art,
    required String background,
    required String? sound,
  }) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final sharer = ref.read(sharerProvider);
    // The screen may draw another while this one is being made.
    final own = art.copy();
    try {
      // The same video again is the one already made.
      final all = await ref.read(madeVideosProvider.future);
      final made =
          all.where((video) => video.design == design).firstOrNull ??
          await ref
              .read(videoMakerProvider.notifier)
              .make(
                design: design,
                timeline: own.timeline,
                pictures: _ArtPictures(own, design.scene),
                background: background,
                sound: sound,
              );
      if (made != null) await sharer.shareVideo(made.path);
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
    final timeline = ref.watch(
      videoTimelineProvider(
        VideoSpeech(
          editionId: design.editionId,
          reciterId: design.reciterId,
          range: design.range,
          firstWord: design.firstWord,
          lastWord: design.lastWord,
        ),
      ),
    );
    final art = texts != null && timeline.hasValue && !timeline.isLoading
        ? _draw(design, timeline.value!, texts)
        : null;
    final film = switch (design.scene) {
      OfferedScene(:final id) => ref.watch(backgroundFilmProvider(id)),
      OwnScene(:final path) => AsyncData(path),
    };
    final sound = design.sound == null
        ? null
        : ref.watch(soundPathProvider(design.sound!)).value;
    final making = ref.watch(videoMakerProvider);
    final voiceFailed = timeline.hasError && !timeline.isLoading;
    final filmFailed = film.hasError && !film.isLoading;
    final isPicture = switch (design.scene) {
      OwnScene(:final isImage) => isImage,
      OfferedScene() => false,
    };
    final ready =
        art != null &&
        film.hasValue &&
        !film.isLoading &&
        (design.sound == null || sound != null);

    final preview = VideoPreview(
      scene: design.scene,
      film: isPicture || film.isLoading ? null : film.value,
      art: art,
      sound: sound,
      gain: design.soundGain,
      waiting: timeline.isLoading || film.isLoading,
      making: making != null,
    );
    final start = widget.start;
    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSegmentedControl<_Tab>(
          segments: {
            _Tab.ayahs: l10n.videoTabAyahs,
            _Tab.background: l10n.videoTabBackground,
            _Tab.sound: l10n.videoTabSound,
            _Tab.style: l10n.videoTabStyle,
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
              _Tab.sound => VideoSoundTab(start: start, design: design),
              _Tab.style => VideoStyleTab(start: start, design: design),
            },
          ),
        ),
      ],
    );
    final length = art == null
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
                      : l10n.videoBackgroundFailed,
                  error: true,
                  action: TextButton(
                    onPressed: () => ref
                      ..invalidate(recitedAyahProvider)
                      ..invalidate(backgroundFilmProvider),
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
              FilledButton.icon(
                key: const ValueKey('videoShare'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppTokens.playButton),
                ),
                onPressed: ready
                    ? () => _share(
                        design: design,
                        art: art,
                        background: film.value!,
                        sound: sound,
                      )
                    : null,
                icon: const Icon(Icons.ios_share_outlined),
                label: Text(
                  length == null
                      ? l10n.videoShareWaiting
                      : l10n.videoShare(videoClock(ref, length)),
                ),
              ),
            ],
          );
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
  const _ArtPictures(this.art, this.scene);

  final VideoArt art;
  final VideoScene scene;

  @override
  Future<Uint8List> stillImage() => art.stillImage();

  @override
  Stream<
    ({Uint8List png, double left, double top, double endMs, Float64List cells})
  >
  lineImages() => art.lineImages();

  @override
  Future<Uint8List> cover() async {
    final behind = await _behind();
    final cover = await art.coverImage(behind);
    behind?.dispose();
    return cover;
  }

  Future<ui.Image?> _behind() async {
    try {
      final buffer = switch (scene) {
        OfferedScene(:final id) => await ui.ImmutableBuffer.fromAsset(
          AppAssets.videoStill(id),
        ),
        OwnScene(:final path, isImage: true) =>
          await ui.ImmutableBuffer.fromFilePath(path),
        OwnScene() => null,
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
