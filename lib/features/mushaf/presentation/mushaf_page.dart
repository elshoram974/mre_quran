import 'dart:math' as math;

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/widgets/app_snack_bar.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_late.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/empty_state.dart';
import '../../bookmarks/application/bookmarks_provider.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/application/quran_text_providers.dart';
import '../../settings/application/settings_provider.dart';
import '../../settings/domain/app_settings.dart';
import '../../settings/application/digits_provider.dart';
import '../../prayer/application/prayer_provider.dart';
import '../application/ayah_selection_provider.dart';
import '../application/reader_immersive_provider.dart';
import '../application/reading_position_provider.dart';
import '../application/svg_page_providers.dart';
import 'ayah_selection_bar.dart';
import 'display_options_sheet.dart';
import 'mushaf_pager.dart';
import 'text_fallback_bar.dart';
import 'printed_mushaf_reminder.dart';
import 'close_hint.dart';
import 'reader_bar.dart';
import 'reader_controls.dart';
import 'reader_navigation.dart';
import 'reader_orientation.dart';
import 'reader_playback_layer.dart';
import 'reader_prayer_pill.dart';

/// The Mushaf tab: the pages, labelled like a printed Mushaf (surah, hizb and
/// juz above, page number below, arrows onward). A tap on the page or an ayah
/// brings up a floating toolbar (index, search, page bookmark), floating
/// controls (the page, which opens the scrubber, and display options), and
/// the tab bar; turning the page
/// puts them away.
///
/// The screen itself is built only when what it is made of changes: the
/// Quran's structure and text, the reader's mode, the screen's insets. The
/// bars and the choosing of ayahs follow their own state in widgets of
/// their own, so showing or hiding the bars, which every turn does, or
/// choosing one more ayah, never builds the pager and its pages again.
class MushafPage extends StatelessWidget {
  const MushafPage({super.key});

  @override
  Widget build(BuildContext context) => const Stack(
    fit: StackFit.expand,
    children: [
      _Reader(),
      // Offers the printed Mushaf's download at its moments; draws nothing.
      // Beside the reader's states, not in one, so an offer on screen lives on
      // while turning to text shows the placeholder. Positioned, so it never
      // sizes the stack.
      PositionedDirectional(start: 0, top: 0, child: PrintedMushafReminder()),
    ],
  );
}

/// The reader in its states: loading, failed, and the pages with their bars.
class _Reader extends ConsumerWidget {
  const _Reader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // The printed pages need only the Quran's structure, so they start
    // loading at once while the text is read beside them; the typeset
    // reader needs the text itself.
    final metadata = ref.watch(quranMetadataProvider);
    final text = ref.watch(quranTextProvider);
    final printed =
        ref.watch(settingsProvider.select((s) => s.value?.readerMode)) !=
        ReaderMode.text;
    // The typeset reader is set in the chosen reading's own text.
    final reading = printed
        ? null
        : ref.watch(editionTextsProvider(ref.watch(printedEditionProvider)));
    // Only whether the page is known: the pager and the bars follow the
    // page themselves.
    final placed = ref.watch(
      readingPositionProvider.select((p) => p.value != null),
    );
    // Rebuilds when the screen's insets change (rotation, navigation mode).
    MediaQuery.viewPaddingOf(context);

    if (metadata.hasError ||
        (!printed && (text.hasError || reading!.hasError))) {
      return EmptyState(
        icon: Icons.error_outline,
        title: l10n.readerLoadError,
        message: '',
        actionLabel: l10n.retry,
        onAction: () => ref
          ..invalidate(quranMetadataProvider)
          ..invalidate(quranTextDataProvider)
          ..invalidate(editionTextsProvider),
      );
    }
    final structure = metadata.value;
    if (structure == null ||
        !placed ||
        (!printed && (!text.hasValue || !reading!.hasValue))) {
      return const _ReaderSkeleton();
    }
    final page = ref.read(readingPositionProvider).value!;
    final scheme = Theme.of(context).colorScheme;

    // The page keeps one size: it fills the screen inside the system insets.
    // The insets come from the screen itself: the shell's Scaffold removes
    // the bottom one while its tab bar shows, which would put the page under
    // Android's navigation bar (drawn over the app, edge to edge, from
    // Android 15). System insets are physical, so the sides stay physical.
    final view = View.of(context);
    final safe = EdgeInsets.fromViewPadding(
      view.viewPadding,
      view.devicePixelRatio,
    );
    // The shell's tab bar floats over the bottom of the page while it shows;
    // the bottom controls sit above it.
    final barRoom = math.max(
      0.0,
      MediaQuery.paddingOf(context).bottom - safe.bottom,
    );
    final bottom = barRoom + AppTokens.readerControlsLift;
    // A wide or short window's rail floats at one side, beside the pages. The
    // reader's own bars start past it, so no control lies under it.
    final rail = ChromeSideRoom.of(context);
    final chromeStart = math.max(AppTokens.spaceMedium, rail.start);
    final chromeEnd = math.max(AppTokens.spaceMedium, rail.end);
    // The pages keep clear of the rail's room. On a window as large as a
    // tablet's, as much is left free at the other side when that costs them
    // little, so the page, or the spine of two facing pages, stands in the
    // middle (on a foldable, on its fold). Where it would cost more, and on a
    // phone on its side, they take all the room past the rail.
    final sides = sideInsets(context);
    final window = MediaQuery.sizeOf(context);
    // How far the middle of the pages' room is from the window's.
    final lean = sides.start + rail.start - sides.end - rail.end;
    var balance = 0.0;
    if (rail.horizontal > 0 &&
        window.shortestSide >= mushafSpreadMinShortestSide) {
      final layout = ref.watch(
        settingsProvider.select((s) => s.value?.readerPageLayout),
      );
      final beside = window.width - sides.horizontal - rail.horizontal;
      final pages = mushafPagesWidth(
        window.height - safe.vertical,
        spread: resolveMushafSpread(
          layout ?? ReaderPageLayout.auto,
          window,
          features: MediaQuery.displayFeaturesOf(context),
        ),
      );
      if (beside - lean.abs() >=
          AppTokens.readerFitLeast * math.min(pages, beside)) {
        balance = lean.abs();
      }
    }
    return ReaderOrientationScope(
      child: _EndChoosingOnBack(
        child: ColoredBox(
          color: scheme.surface,
          child: Padding(
            padding: safe,
            child: _UnderFallbackBar(
              room: rail,
              child: Stack(
                children: [
                  // Whether or not the rail shows, so no text lies under it and
                  // none moves.
                  PositionedDirectional(
                    start: rail.start + (lean < 0 ? balance : 0),
                    end: rail.end + (lean > 0 ? balance : 0),
                    top: 0,
                    bottom: 0,
                    child: MushafPager(
                      metadata: structure,
                      text: text.value,
                      initialPage: page,
                    ),
                  ),
                  PositionedDirectional(
                    top: AppTokens.spaceTiny,
                    start: chromeStart,
                    end: chromeEnd,
                    // The next prayer's pill hangs under the toolbar, and
                    // comes and goes with it.
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ReaderToolbarLayer(metadata: structure),
                        const _ReaderPrayerLayer(),
                      ],
                    ),
                  ),
                  // The closing hint stands on the controls and the player,
                  // and comes down with them when the bars go away.
                  PositionedDirectional(
                    bottom: bottom,
                    start: chromeStart,
                    end: chromeEnd,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const ReaderCloseHintLayer(),
                        _BarsRoom(
                          child: Stack(
                            alignment: AlignmentDirectional.bottomCenter,
                            children: [
                              _ReaderControlsLayer(metadata: structure),
                              // A recitation going on keeps its controls here
                              // once the choosing is over, above the page
                              // controls.
                              const ReaderPlaybackLayer(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // While ayahs are being chosen, their count and actions take
                  // the controls' place, and move out of the way of the ayahs
                  // being tapped.
                  Positioned.fill(
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: chromeStart - AppTokens.spaceMedium,
                        end: chromeEnd - AppTokens.spaceMedium,
                      ),
                      child: AyahSelectionLayer(
                        top: AppTokens.spaceTiny,
                        bottom: bottom,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Back ends the choosing of ayahs before it leaves the reader. Only this
/// follows whether ayahs are being chosen; the reader under it is built
/// once and handed back as it is.
class _EndChoosingOnBack extends ConsumerWidget {
  const _EndChoosingOnBack({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choosing = ref.watch(ayahSelectionProvider.select((s) => s != null));
    return PopScope(
      canPop: !choosing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ref.read(ayahSelectionProvider.notifier).clear();
      },
      child: child,
    );
  }
}

/// Gives up [child]'s height while the bars are away, so what stands on it
/// comes down. The child stays where it is and leaves by its own motion. The
/// room comes back at once: nothing that returns may stand under the hint, or
/// outside where it can be touched.
class _BarsRoom extends ConsumerWidget {
  const _BarsRoom({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final away = ref.watch(readerImmersiveProvider);
    return AnimatedAlign(
      alignment: AlignmentDirectional.bottomCenter,
      heightFactor: away ? 0 : 1,
      duration: !away || MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppTokens.motionReaderBars,
      curve: Curves.easeOutCubic,
      child: child,
    );
  }
}

/// Slides [child] in from [from] (a share of its own size) and fades it in
/// while [shown], and back out again, as the reader's bars come and go.
class _Appear extends StatelessWidget {
  const _Appear({required this.shown, required this.from, required this.child});

  final bool shown;
  final Offset from;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppTokens.motionReaderBars;
    return IgnorePointer(
      ignoring: !shown,
      child: AnimatedSlide(
        offset: shown ? Offset.zero : from,
        duration: duration,
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: shown ? 1 : 0,
          duration: duration,
          child: child,
        ),
      ),
    );
  }
}

/// The floating toolbar at the top of the reader: the index, search, the
/// page's bookmark and the bookmarks. Shown while the bars are.
class _ReaderToolbarLayer extends ConsumerWidget {
  const _ReaderToolbarLayer({required this.metadata});

  final QuranMetadata metadata;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final shown = !ref.watch(readerImmersiveProvider);
    final page = ref.watch(readingPositionProvider).value ?? 1;
    final onPage = metadata.ayahsOnPage(page);
    final bookmarked = ref.watch(bookmarkedRefsProvider);
    final marked = onPage.where(bookmarked.contains).toList();
    final scheme = Theme.of(context).colorScheme;
    final features = ref.watch(featuresProvider);
    final bookmarks = features.has(AppFeature.bookmarks);

    Future<void> open(AppRoute route) => openReaderRoute(context, ref, route);

    Future<void> togglePageBookmark() async {
      final notifier = ref.read(bookmarksProvider.notifier);
      final messenger = ScaffoldMessenger.maybeOf(context);
      final message = marked.isEmpty
          ? l10n.bookmarkAdded
          : l10n.bookmarkRemoved;
      if (marked.isEmpty) {
        await notifier.toggle(onPage.first);
      } else {
        for (final ayah in marked) {
          await notifier.remove(ayah);
        }
      }
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(AppSnackBar(message));
    }

    Widget icon(IconData data, String tooltip, VoidCallback onPressed) =>
        IconButton(
          icon: Icon(data),
          color: scheme.primary,
          tooltip: tooltip,
          onPressed: onPressed,
        );

    return _Appear(
      shown: shown,
      from: const Offset(0, -0.4),
      child: ReaderToolbar(
        menu: icon(Icons.menu_rounded, l10n.readerMenu, () {
          open(AppRoute.quranIndex);
        }),
        searchLabel: l10n.searchQuran,
        onSearch: features.has(AppFeature.quranSearch)
            ? () => open(AppRoute.quranSearch)
            : null,
        beforeSearch: [
          if (bookmarks)
            icon(
              marked.isEmpty
                  ? Icons.bookmark_add_outlined
                  : Icons.bookmark_added_rounded,
              marked.isEmpty ? l10n.bookmarkPage : l10n.removePageBookmark,
              togglePageBookmark,
            ),
        ],
        actions: [
          // The bookmarks, where they are kept: the index's last list.
          if (bookmarks)
            icon(
              Icons.bookmarks_outlined,
              l10n.bookmarks,
              () => openReaderBookmarks(context, ref),
            ),
        ],
      ),
    );
  }
}

/// What is awaited and the time left to it, centred under the toolbar while
/// the bars show and no ayahs are being chosen (whose bar may sit up here).
/// Nothing at all while there is no place to count prayers for. Its clock
/// stops while it is hidden, so nothing ticks while the page is read.
class _ReaderPrayerLayer extends ConsumerWidget {
  const _ReaderPrayerLayer();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final awaited = ref.watch(awaitedMomentProvider);
    if (awaited == null) return const SizedBox.shrink();
    final opens = ref.watch(
      featuresProvider.select((f) => f.has(AppFeature.prayerTimes)),
    );
    final immersive = ref.watch(readerImmersiveProvider);
    final choosing = ref.watch(ayahSelectionProvider.select((s) => s != null));
    final shown = !immersive && !choosing;
    // No room above: the pill's own 48dp of touch keeps it off the toolbar.
    return Align(
      alignment: AlignmentDirectional.center,
      child: _Appear(
        shown: shown,
        from: const Offset(0, -0.4),
        child: TickerMode(
          enabled: shown,
          child: ReaderPrayerPill(
            awaited: awaited,
            onTap: opens ? () => context.go(AppRoute.prayerTimes.path) : null,
          ),
        ),
      ),
    );
  }
}

/// The floating controls at the bottom of the reader: where the reader is
/// (a tap opens the page scrubber) and the display options. Everything else
/// lives in the display sheet. Shown while the bars are and no ayahs are
/// being chosen, whose bar takes their place.
class _ReaderControlsLayer extends ConsumerWidget {
  const _ReaderControlsLayer({required this.metadata});

  final QuranMetadata metadata;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final immersive = ref.watch(readerImmersiveProvider);
    final choosing = ref.watch(ayahSelectionProvider.select((s) => s != null));
    final page = ref.watch(readingPositionProvider).value ?? 1;
    final digits = ref.watch(digitsFormatterProvider);
    return _Appear(
      shown: !immersive && !choosing,
      from: const Offset(0, 0.4),
      child: ReaderControls(
        metadata: metadata,
        page: page,
        digits: digits,
        onPage: (target) => goToReaderPage(ref, target),
        onEnterNumber: () => askReaderPage(
          context,
          page: page,
          pageCount: metadata.pageCount,
          digits: digits,
        ),
        onDisplayOptions: () => showDisplayOptions(context),
        onSurah: () => openReaderRoute(
          context,
          ref,
          AppRoute.quranIndex,
          opening: IndexOpening.surah,
        ),
      ),
    );
  }
}

/// The reader's placeholder before its first page. What it waits for is on
/// the phone and usually comes in a moment, so it only shows after
/// [AppTokens.loaderDelay]: a quick open never flashes it.
/// Keeps the [TextFallbackBar] over the pages for as long as the typeset
/// text stands in for them, clear of a rail taking [room] at its side.
class _UnderFallbackBar extends ConsumerWidget {
  const _UnderFallbackBar({required this.room, required this.child});

  final EdgeInsetsDirectional room;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standingIn = ref.watch(
      settingsProvider.select((s) {
        final settings = s.value;
        return settings != null &&
            settings.textUntilOnline &&
            settings.readerMode == ReaderMode.text;
      }),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (standingIn) Padding(padding: room, child: const TextFallbackBar()),
        Expanded(child: child),
      ],
    );
  }
}

class _ReaderSkeleton extends StatelessWidget {
  const _ReaderSkeleton();

  @override
  Widget build(BuildContext context) => AppLate(
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: AppShimmer(
          // A phone on its side is shorter than the placeholder; clip it rather
          // than overflow.
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Column(
              children: [
                const SkeletonBox(height: 48),
                const SizedBox(height: 24),
                for (var i = 0; i < 9; i++) ...[
                  const SkeletonBox(height: 22),
                  const SizedBox(height: 18),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
