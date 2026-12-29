import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/assets/app_assets.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/sharing/sharer.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_action_strip.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../recitation/application/recitation_controller.dart';
import '../../recitation/data/reciters_catalogue.dart';
import '../../recitation/presentation/recitation_storage_format.dart';
import '../../settings/application/digits_provider.dart';
import '../application/ayah_video_providers.dart';
import '../application/video_favourites.dart';
import '../data/video_exporter.dart';
import '../domain/made_video.dart';
import '../domain/video_background.dart';
import '../domain/video_shape.dart';
import 'made_videos.dart';
import 'video_film.dart';
import 'video_preview.dart' show VideoFullButton;
import 'video_words.dart';

/// What is said once a video is saved at [place].
String videoSavedWords(AppLocalizations l10n, SavedPlace place) =>
    switch (place) {
      SavedPlace.downloads => l10n.videoSavedToDownloads,
      SavedPlace.phone => l10n.videoSavedToPhone,
    };

/// Saves [video] where the phone's other apps find it, and says how it went.
Future<void> saveVideoToPhone(
  BuildContext context,
  WidgetRef ref,
  MadeVideo video,
) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.maybeOf(context);
  // Told apart by when it was made.
  final name = '${AppConfig.name} ${video.id}.mp4';
  try {
    final place = await ref
        .read(videoExporterProvider)
        .saveToPhone(video.path, name);
    if (place != null) {
      messenger?.showSnackBar(AppSnackBar(videoSavedWords(l10n, place)));
    }
  } on VideoExportException {
    messenger?.showSnackBar(AppSnackBar(l10n.videoSaveFailed));
  }
}

/// Opens the videos made before, at the one with id [madeId], or the
/// backgrounds, at the one with id [backgroundId]; gives the background the
/// person took, if they took one.
Future<String?> watchVideos(
  BuildContext context, {
  String? madeId,
  String? backgroundId,
}) => GoRouter.of(context).push<String>(
  ayahVideoWatchLocation(madeId: madeId, backgroundId: backgroundId),
);

/// Videos one after the other, swiped between: those the person made, which
/// play with their sound and lead on to the next, or the backgrounds, which
/// go round while the person chooses.
class VideoViewerPage extends ConsumerStatefulWidget {
  /// Creates the page, opening on the video with id [madeId], or else on the
  /// background with id [backgroundId].
  const VideoViewerPage({super.key, this.madeId, this.backgroundId});

  /// The made video first shown.
  final String? madeId;

  /// The background first shown.
  final String? backgroundId;

  @override
  ConsumerState<VideoViewerPage> createState() => _VideoViewerPageState();
}

class _VideoViewerPageState extends ConsumerState<VideoViewerPage> {
  late final VideoExporter _exporter = ref.read(videoExporterProvider);
  late final AppLifecycleListener _life;
  PageController? _pages;
  int _page = 0;
  List<String>? _order;

  /// The film open, what it was opened from, and how it plays.
  VideoLoop? _loop;
  String? _source;
  VideoState? _state;
  int _asked = 0;
  Timer? _poll;

  /// Whether the person paused it.
  bool _paused = false;

  /// Whether the video has the whole screen.
  bool _full = false;
  final GlobalKey _viewer = GlobalKey(debugLabel: 'videoPages');

  bool get _made => widget.madeId != null;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onHide: () => _play(false));
    if (_made) {
      _poll = Timer.periodic(const Duration(milliseconds: 250), (_) {
        unawaited(_read());
      });
    }
  }

  @override
  void dispose() {
    _asked++;
    _poll?.cancel();
    _life.dispose();
    _pages?.dispose();
    final loop = _loop;
    if (loop != null) _exporter.closeLoop(loop.texture).ignore();
    super.dispose();
  }

  Future<void> _read() async {
    if (_loop == null) return;
    final asked = _asked;
    final state = await _exporter.videoState();
    if (!mounted || asked != _asked || state == null) return;
    final ended = state.ended && !(_state?.ended ?? false);
    setState(() => _state = state);
    if (ended) _next();
  }

  /// On to the next when one is over.
  void _next() {
    final count = ref.read(madeVideosProvider).value?.length ?? 0;
    final pages = _pages;
    if (pages == null || _page >= count - 1) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      pages.jumpToPage(_page + 1);
    } else {
      unawaited(
        pages.nextPage(
          duration: AppTokens.motionMedium,
          curve: Curves.easeInOut,
        ),
      );
    }
  }

  Future<void> _open(String source) async {
    final asked = ++_asked;
    _source = source;
    setState(() {
      _loop = null;
      _state = null;
    });
    // A video heard takes the recitation's place.
    if (_made) await ref.read(recitationControllerProvider.notifier).pause();
    if (!mounted || asked != _asked) return;
    VideoLoop? loop;
    try {
      loop = await _exporter.openLoop(source, sound: _made, loop: !_made);
      if (_paused && asked == _asked) await _exporter.playVideo(false);
    } on VideoExportException {
      // The still stays where the film would move.
    }
    if (mounted && asked == _asked) {
      setState(() => _loop = loop);
    } else if (loop != null) {
      _exporter.closeLoop(loop.texture).ignore();
    }
  }

  void _play(bool playing) {
    if (_loop == null) return;
    setState(() => _paused = !playing);
    unawaited(_exporter.playVideo(playing));
  }

  /// Whether the video is at rest: paused, or over with none after it.
  bool get _resting =>
      _paused ||
      (_state != null && !_state!.playing && !_state!.ended) ||
      (_state?.ended ?? false);

  void _turned(int page) => setState(() {
    _page = page;
    _paused = false;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final kept = _made
        ? ref.watch(madeVideosProvider).value
        : const <MadeVideo>[];
    // In the order they had when the page opened: one marked meanwhile does
    // not move from under the person.
    _order ??= kept?.map((video) => video.id).toList();
    final made = kept == null
        ? null
        : [for (final id in _order!) ...kept.where((video) => video.id == id)];
    final backgrounds = _made
        ? const <VideoBackground>[]
        : ref.watch(videoBackgroundsProvider).value;
    final title = _made ? l10n.videoMineTitle : l10n.videoBackgroundsTitle;
    if (made == null || backgrounds == null) {
      return AppPageScaffold(
        title: title,
        loading: true,
        body: const SizedBox.expand(),
      );
    }
    final count = _made ? made.length : backgrounds.length;
    if (count == 0) {
      return AppPageScaffold(
        title: title,
        body: Center(child: Text(l10n.videoNoneLeft)),
      );
    }
    if (_pages == null) {
      final first = _made
          ? made.indexWhere((video) => video.id == widget.madeId)
          : backgrounds.indexWhere((b) => b.id == widget.backgroundId);
      _page = first < 0 ? 0 : first;
      _pages = PageController(initialPage: _page);
    }
    final page = _page.clamp(0, count - 1);

    // A background not yet on the phone is played from where it is kept while
    // it downloads, and from the phone once it is here.
    final String? source;
    if (_made) {
      source = made[page].path;
    } else {
      final background = backgrounds[page];
      final film = ref.watch(backgroundFilmProvider(background.id));
      source = film.hasValue && !film.isLoading
          ? film.value!
          : ref.watch(backgroundAddressProvider(background.id));
    }
    if (source != null && source != _source) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && source != _source) unawaited(_open(source!));
      });
    }

    final viewer = PageView.builder(
      key: _viewer,
      controller: _pages,
      onPageChanged: _turned,
      itemCount: count,
      itemBuilder: (context, i) => _Frame(
        aspectRatio:
            (_made ? made[i].design.shape : VideoShape.tall).aspectRatio,
        still: _made
            ? Image.file(
                File(made[i].still),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              )
            : Image.asset(
                AppAssets.videoStill(backgrounds[i].id),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
        loop: i == page && source == _source ? _loop : null,
        resting: i == page && _resting,
        label: _resting ? l10n.videoResume : l10n.videoStopPlaying,
        onTap: () => _play(_resting),
        full: _full,
        onFull: () => setState(() => _full = !_full),
      ),
    );
    if (_full) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) setState(() => _full = false);
        },
        child: Scaffold(
          backgroundColor: AppPalette.videoShade,
          body: SafeArea(child: viewer),
        ),
      );
    }
    final details = _made
        ? _MadeDetails(
            video: made[page],
            state: _state,
            onSeek: (ms) {
              unawaited(_exporter.seekVideo(ms));
              if (_state case final state?) {
                setState(
                  () => _state = (
                    ms: ms,
                    totalMs: state.totalMs,
                    playing: state.playing,
                    ended: false,
                  ),
                );
              }
            },
            onLeave: () => _play(false),
          )
        : _BackgroundDetails(
            background: backgrounds[page],
            number:
                backgrounds
                    .take(page)
                    .where((b) => b.section == backgrounds[page].section)
                    .length +
                1,
          );
    return AppPageScaffold(
      title: title,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppTokens.gutterCompact,
            vertical: AppTokens.spaceSmall,
          ),
          child: LayoutBuilder(
            builder: (context, room) => room.maxWidth > room.maxHeight
                ? Row(
                    spacing: AppTokens.gutterWide,
                    children: [
                      Expanded(flex: 2, child: viewer),
                      Expanded(
                        flex: 3,
                        child: Center(
                          child: SingleChildScrollView(child: details),
                        ),
                      ),
                    ],
                  )
                : Column(
                    spacing: AppTokens.spaceSmall,
                    children: [
                      Expanded(child: viewer),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: room.maxHeight / 2,
                        ),
                        child: SingleChildScrollView(child: details),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// One video's picture: its still, and its film over it while it is open.
class _Frame extends StatelessWidget {
  const _Frame({
    required this.aspectRatio,
    required this.still,
    required this.loop,
    required this.resting,
    required this.label,
    required this.onTap,
    required this.full,
    required this.onFull,
  });

  final bool full;
  final VoidCallback onFull;
  final double aspectRatio;
  final Widget still;
  final VideoLoop? loop;
  final bool resting;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final film = loop;
    return Center(
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppTokens.radiusCard),
          child: Semantics(
            button: true,
            label: label,
            onTap: onTap,
            child: GestureDetector(
              onTap: onTap,
              child: ColoredBox(
                color: AppPalette.videoShade,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    still,
                    if (film != null)
                      FittedBox(
                        fit: BoxFit.cover,
                        clipBehavior: Clip.hardEdge,
                        child: VideoFilm(film),
                      ),
                    PositionedDirectional(
                      top: AppTokens.spaceSmall,
                      end: AppTokens.spaceSmall,
                      child: VideoFullButton(full: full, onPressed: onFull),
                    ),
                    if (resting)
                      const Center(
                        child: Icon(
                          Icons.play_circle_outline_rounded,
                          color: AppPalette.videoInk,
                          size: AppTokens.playButton,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A name, what is under it, and the mark of a favourite.
class _Heading extends StatelessWidget {
  const _Heading({
    required this.title,
    required this.subtitle,
    required this.favourite,
    required this.onFavourite,
  });

  final String title;
  final String subtitle;
  final bool favourite;
  final VoidCallback onFavourite;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Row(
      spacing: AppTokens.spaceSmall,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          key: const ValueKey('videoFavourite'),
          isSelected: favourite,
          tooltip: favourite ? l10n.videoUnfavourite : l10n.videoFavourite,
          icon: const Icon(Icons.star_outline_rounded),
          selectedIcon: Icon(
            Icons.star_rounded,
            color: theme.colorScheme.primary,
          ),
          onPressed: onFavourite,
        ),
      ],
    );
  }
}

class _MadeDetails extends ConsumerWidget {
  const _MadeDetails({
    required this.video,
    required this.state,
    required this.onSeek,
    required this.onLeave,
  });

  final MadeVideo video;
  final VideoState? state;
  final ValueChanged<int> onSeek;

  /// Stops it, as the person turns to something else.
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final metadata = ref.watch(quranMetadataProvider).value;
    final supported = ref.watch(videoSupportedProvider).value ?? false;
    final reciter = RecitersCatalogue.byId(video.design.reciterId);
    final total = video.length.inMilliseconds;
    final now = (state?.ms ?? 0).clamp(0, total);
    String clock(num ms) => videoClock(ref, Duration(milliseconds: ms.round()));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTokens.spaceSmall,
      children: [
        Slider(
          key: const ValueKey('videoSeek'),
          value: now.toDouble(),
          max: total.toDouble(),
          semanticFormatterCallback: clock,
          onChanged: state == null ? null : (ms) => onSeek(ms.round()),
        ),
        _Heading(
          title: metadata == null
              ? ''
              : videoRangeText(context, ref, metadata, video.design.range),
          subtitle: [
            ?reciter?.name(l10n.localeName),
            '${clock(now)} / ${clock(total)}',
            formatStorageSize(l10n, video.bytes, digits),
          ].join(' · '),
          favourite: video.favourite,
          onFavourite: () => ref
              .read(madeVideosProvider.notifier)
              .setFavourite(video.id, favourite: !video.favourite),
        ),
        AppActionStrip(
          actions: [
            AppStripAction(
              icon: Icons.share_outlined,
              label: l10n.videoReshare,
              onTap: () {
                onLeave();
                unawaited(ref.read(sharerProvider).shareVideo(video.path));
              },
            ),
            AppStripAction(
              icon: Icons.download_outlined,
              label: l10n.videoSave,
              onTap: () => saveVideoToPhone(context, ref, video),
            ),
            if (supported)
              AppStripAction(
                icon: Icons.tune_rounded,
                label: l10n.videoEdit,
                onTap: () {
                  onLeave();
                  unawaited(
                    GoRouter.of(context)
                        .pushReplacement(madeVideoLocation(video)),
                  );
                },
              ),
            AppStripAction(
              icon: Icons.delete_outline,
              label: l10n.videoDelete,
              onTap: () async {
                onLeave();
                final videos = ref.read(madeVideosProvider.notifier);
                final sure = await AppConfirmSheet.show(
                  context: context,
                  title: l10n.videoDeleteTitle,
                  message: l10n.videoDeleteMessage,
                  confirmLabel: l10n.videoDelete,
                  cancelLabel: l10n.videoStop,
                  icon: Icons.delete_outline,
                  destructive: true,
                );
                if (sure) await videos.delete(video.id);
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _BackgroundDetails extends ConsumerWidget {
  const _BackgroundDetails({required this.background, required this.number});

  final VideoBackground background;
  final int number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final favourites =
        ref.watch(favouriteBackgroundsProvider).value ?? const [];
    final here =
        background.shipped ||
        (ref
                .watch(downloadedBackgroundsProvider)
                .value
                ?.ids
                .contains(background.id) ??
            false);
    final progress = ref.watch(backgroundProgressProvider(background.id));
    final failed = ref.watch(backgroundFilmProvider(background.id)).hasError;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTokens.spaceSmall,
      children: [
        _Heading(
          title: l10n.videoBackgroundName(
            context.sectionName(background.section),
            digits('$number'),
          ),
          subtitle: progress != null
              ? l10n.videoDownloading(digits('${(progress * 100).round()}'))
              : here
              ? l10n.videoOnPhone
              : failed
              ? l10n.videoBackgroundFailed
              : formatStorageSize(l10n, background.bytes, digits),
          favourite: favourites.contains(background.id),
          onFavourite: () => ref
              .read(favouriteBackgroundsProvider.notifier)
              .toggle(background.id),
        ),
        if (progress != null) LinearProgressIndicator(value: progress),
        FilledButton.icon(
          key: const ValueKey('videoUseBackground'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(AppTokens.playButton),
          ),
          onPressed: () => context.pop(background.id),
          icon: const Icon(Icons.check_rounded),
          label: Text(l10n.videoUseBackground),
        ),
      ],
    );
  }
}
