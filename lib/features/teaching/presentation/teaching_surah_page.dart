import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/quran_colors.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../../../core/widgets/app_switch_tile.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/keep_screen_awake.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/application/quran_text_providers.dart';
import '../../quran_text/domain/quran_text.dart';
import '../../recitation/application/recitation_controller.dart';
import '../../recitation/data/reciters_catalogue.dart';
import '../../recitation/presentation/player_controls.dart';
import '../../recitation/presentation/span_download_button.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/application/reading_font_scale_provider.dart';
import '../../settings/presentation/reading_text_pinch.dart';
import '../application/teaching_providers.dart';
import '../domain/teaching.dart';

/// Where a lesson is in the player.
typedef _Lesson = ({
  int ayah,
  RecitationStatus status,
  RecitationErrorKind? error,
});

/// What was picked when a surah was heard to its end.
enum _Then { again, following }

/// One surah's lesson: the ayah being learnt, large, its teacher, and three
/// big buttons that stay at the bottom.
///
/// Playing goes from the shown ayah to the end of the surah, each ayah as many
/// times as chosen; the shown ayah follows what is heard. It opens where the
/// lesson of this surah was left.
class TeachingSurahPage extends ConsumerStatefulWidget {
  /// Creates the lesson of [surah].
  const TeachingSurahPage({super.key, required this.surah});

  /// Surah number, one of [teachingSurahs].
  final int surah;

  @override
  ConsumerState<TeachingSurahPage> createState() => _TeachingSurahPageState();
}

class _TeachingSurahPageState extends ConsumerState<TeachingSurahPage> {
  /// The ayah shown while nothing of this lesson is in the player.
  int _ayah = 1;

  /// Whether the place left last time has been taken up.
  bool _restored = false;

  _Lesson? _lessonOf(RecitationState state) {
    final item = state.item;
    if (item == null || !state.queue.lesson || item.surah != widget.surah) {
      return null;
    }
    return (ayah: item.ayah, status: state.status, error: state.error);
  }

  Future<void> _play(Surah surah, int ayah, TeachingProgress progress) {
    final language = Localizations.localeOf(context).languageCode;
    return ref
        .read(recitationControllerProvider.notifier)
        .playSpan(
          from: AyahRef(surah.number, ayah),
          to: AyahRef(surah.number, surah.ayahCount),
          reciterId: progress.teacher.reciterId,
          repeatEach: progress.repeat,
          title: surah.nameIn(language),
          lesson: true,
        );
  }

  void _keep(int surah, int ayah) =>
      unawaited(ref.read(teachingProvider.notifier).setPlace(surah, ayah));

  /// The surah was heard to its end: says so, and offers what comes next.
  Future<void> _finished(Surah surah, Surah? following) async {
    setState(() => _ayah = 1);
    _keep(surah.number, 1);
    // Not over another page or sheet.
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final then = await AppSheet.show<_Then>(
      context: context,
      builder: (_) => _DoneSheet(surah: surah, following: following),
    );
    if (!mounted || then == null) return;
    switch (then) {
      case _Then.again:
        final progress = ref.read(teachingProvider).value;
        await _play(surah, 1, progress ?? const TeachingProgress());
      case _Then.following:
        if (following == null) return;
        _keep(following.number, 1);
        context.pushReplacement(AppRoute.teachingSurahPath(following.number));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final digits = ref.watch(digitsFormatterProvider);
    final text = ref.watch(quranTextProvider);
    final saved = ref.watch(teachingProvider).value;
    final progress = saved ?? const TeachingProgress();
    final surah = text.value?.metadata.surah(widget.surah);
    if (!_restored && saved != null && surah != null) {
      _restored = true;
      if (saved.place case final place? when place.surah == widget.surah) {
        _ayah = place.ayah.clamp(1, surah.ayahCount);
      }
    }
    final lesson = ref.watch(recitationControllerProvider.select(_lessonOf));
    if (lesson != null) _ayah = lesson.ayah;
    ref.listen(recitationControllerProvider.select(_lessonOf), (before, after) {
      if (after != null && after.ayah != before?.ayah) {
        _keep(widget.surah, after.ayah);
      }
    });
    ref.listen(lessonEndProvider, (_, end) {
      if (end == null || end.surah != widget.surah || surah == null) return;
      final next = teachingSurahs.indexOf(widget.surah) + 1;
      unawaited(
        _finished(
          surah,
          next < teachingSurahs.length
              ? text.requireValue.metadata.surah(teachingSurahs[next])
              : null,
        ),
      );
    });
    final sounding =
        lesson?.status == RecitationStatus.playing ||
        lesson?.status == RecitationStatus.loading;
    final basmala =
        lesson != null &&
        ref.watch(recitationControllerProvider.select((s) => s.basmalaPlaying));
    final player = ref.read(recitationControllerProvider.notifier);

    /// Plays on from [ayah] with [choice]; a paused lesson stays silent, and
    /// the next play starts from what is shown.
    void carryOn(Surah surah, int ayah, TeachingProgress choice) {
      if (lesson == null) return;
      unawaited(sounding ? _play(surah, ayah, choice) : player.stop());
    }

    void goTo(Surah surah, int ayah) {
      setState(() => _ayah = ayah);
      _keep(surah.number, ayah);
      carryOn(surah, ayah, progress);
    }

    void playOrPause(Surah surah) {
      if (sounding) {
        unawaited(player.pause());
      } else if (lesson != null) {
        unawaited(player.resume());
      } else {
        _keep(surah.number, _ayah);
        unawaited(_play(surah, _ayah, progress));
      }
    }

    return AppPageScaffold(
      title: surah?.nameIn(language) ?? l10n.teachingTitle,
      loading: text.isLoading && !text.hasValue,
      body: text.hasError && !text.hasValue
          ? EmptyState(
              icon: Icons.error_outline,
              title: l10n.teachingLoadError,
              message: '',
              actionLabel: l10n.retry,
              onAction: () => ref.invalidate(quranTextProvider),
            )
          : surah == null
          ? const SizedBox.shrink()
          : KeepScreenAwake(
              enabled: sounding,
              child: Column(
                children: [
                  Expanded(
                    // The bar below keeps clear of the system's bottom edge.
                    child: MediaQuery.removePadding(
                      context: context,
                      removeBottom: true,
                      child: Builder(
                        builder: (context) => ContentContainer(
                          maxWidth: AppTokens.readingMaxWidth,
                          child: ListView(
                            padding: pagePadding(context),
                            children: [
                              if (lesson?.error case final error?
                                  when lesson?.status ==
                                      RecitationStatus.error) ...[
                                AppNotice(
                                  playerErrorMessage(l10n, error),
                                  important: true,
                                  action: FilledButton.tonalIcon(
                                    onPressed: () => unawaited(player.resume()),
                                    icon: const Icon(Icons.refresh_rounded),
                                    label: Text(l10n.retry),
                                  ),
                                ),
                                const SizedBox(height: AppTokens.spaceMedium),
                              ],
                              _AyahCard(
                                text: text.requireValue,
                                ayah: AyahRef(surah.number, _ayah),
                              ),
                              const SizedBox(height: AppTokens.spaceMedium),
                              Text(
                                basmala
                                    ? l10n.basmalaName
                                    : l10n.teachingAyahOf(
                                        digits(_ayah),
                                        digits(surah.ayahCount),
                                      ),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppTokens.spaceSmall),
                              // How far into the surah, at a glance; the line
                              // above says it in words.
                              ExcludeSemantics(
                                child: LinearProgressIndicator(
                                  key: const ValueKey('lesson-progress'),
                                  value: basmala ? 0 : _ayah / surah.ayahCount,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _ayah > 1
                                    ? () => goTo(surah, 1)
                                    : null,
                                icon: const Icon(Icons.replay_rounded),
                                label: Text(l10n.teachingFromStart),
                              ),
                              const SizedBox(height: AppTokens.spaceLarge),
                              AppSectionHeader(title: l10n.teachingRepeatTitle),
                              AppSegmentedControl<int>(
                                segments: {
                                  for (final times in TeachingProgress.repeats)
                                    times: digits(times),
                                },
                                value: progress.repeat,
                                onChanged: (times) {
                                  unawaited(
                                    ref
                                        .read(teachingProvider.notifier)
                                        .setRepeat(times),
                                  );
                                  carryOn(
                                    surah,
                                    _ayah,
                                    progress.copyWith(repeat: times),
                                  );
                                },
                              ),
                              const SizedBox(height: AppTokens.spaceLarge),
                              AppSectionHeader(
                                title: l10n.teachingTeacherTitle,
                              ),
                              AppSegmentedControl<Teacher>(
                                segments: {
                                  Teacher.withChildren:
                                      l10n.teachingTeacherChildren,
                                  Teacher.withPause: l10n.teachingTeacherPause,
                                },
                                value: progress.teacher,
                                onChanged: (teacher) {
                                  unawaited(
                                    ref
                                        .read(teachingProvider.notifier)
                                        .setTeacher(teacher),
                                  );
                                  carryOn(
                                    surah,
                                    _ayah,
                                    progress.copyWith(teacher: teacher),
                                  );
                                },
                              ),
                              const SizedBox(height: AppTokens.spaceSmall),
                              Text(switch (progress.teacher) {
                                Teacher.withChildren =>
                                  l10n.teachingTeacherChildrenNote,
                                Teacher.withPause =>
                                  l10n.teachingTeacherPauseNote,
                              }, style: theme.textTheme.bodyMedium),
                              const SizedBox(height: AppTokens.spaceLarge),
                              AppSwitchTile(
                                icon: Icons.star_outline_rounded,
                                title: l10n.teachingMarkMemorised,
                                value: progress.memorised.contains(
                                  surah.number,
                                ),
                                onChanged: saved == null
                                    ? null
                                    : (memorised) => unawaited(
                                        ref
                                            .read(teachingProvider.notifier)
                                            .setMemorised(
                                              surah.number,
                                              memorised: memorised,
                                            ),
                                      ),
                              ),
                              if (ref
                                  .watch(featuresProvider)
                                  .has(AppFeature.recitationDownloads)) ...[
                                const SizedBox(height: AppTokens.spaceMedium),
                                SpanDownloadButton(
                                  reciter: RecitersCatalogue.byId(
                                    progress.teacher.reciterId,
                                  )!,
                                  from: AyahRef(surah.number, 1),
                                  to: AyahRef(surah.number, surah.ayahCount),
                                  name: surah.nameIn(language),
                                  title: l10n.teachingOffline,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  _LessonControls(
                    sounding: sounding,
                    onPrevious: _ayah > 1 ? () => goTo(surah, _ayah - 1) : null,
                    onPlay: saved == null ? null : () => playOrPause(surah),
                    // After the basmala comes the ayah it opens. A paused
                    // lesson stays silent.
                    onNext: basmala
                        ? () => sounding
                              ? unawaited(player.next())
                              : goTo(surah, 1)
                        : _ayah < surah.ayahCount
                        ? () => goTo(surah, _ayah + 1)
                        : null,
                  ),
                ],
              ),
            ),
    );
  }
}

/// The lesson's buttons: the ayah before, play or pause, the ayah after. They
/// stay at the bottom, so none has to be looked for.
class _LessonControls extends StatelessWidget {
  const _LessonControls({
    required this.sounding,
    required this.onPrevious,
    required this.onPlay,
    required this.onNext,
  });

  final bool sounding;
  final VoidCallback? onPrevious;
  final VoidCallback? onPlay;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final sides = sideInsets(context);
    final step = IconButton.styleFrom(
      minimumSize: const Size.square(AppTokens.badgeLarge),
    );
    return Material(
      color: theme.colorScheme.surfaceContainer,
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          AppTokens.gutterCompact + sides.start,
          AppTokens.spaceMedium,
          AppTokens.gutterCompact + sides.end,
          AppTokens.spaceMedium + MediaQuery.paddingOf(context).bottom,
        ),
        child: ContentContainer(
          maxWidth: AppTokens.readingMaxWidth,
          child: Row(
            children: [
              IconButton.filledTonal(
                style: step,
                tooltip: l10n.previousAyah,
                onPressed: onPrevious,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: AppTokens.spaceMedium),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(AppTokens.badgeLarge),
                    textStyle: theme.textTheme.titleMedium,
                  ),
                  onPressed: onPlay,
                  icon: Icon(
                    sounding ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                  label: Text(
                    sounding ? l10n.teachingPause : l10n.teachingPlay,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.spaceMedium),
              IconButton.filledTonal(
                style: step,
                tooltip: l10n.nextAyah,
                onPressed: onNext,
                icon: const Icon(Icons.arrow_forward_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Said at the end of a surah: well done, and the three things to do next.
class _DoneSheet extends ConsumerWidget {
  const _DoneSheet({required this.surah, required this.following});

  final Surah surah;
  final Surah? following;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final memorised = ref.watch(
      teachingProvider.select(
        (p) => p.value?.memorised.contains(surah.number) ?? false,
      ),
    );
    const tall = Size.fromHeight(AppTokens.minTarget);
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        AppTokens.spaceTiny,
        AppTokens.gutterCompact,
        MediaQuery.paddingOf(context).bottom + AppTokens.gutterWide,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(
              Icons.star_rounded,
              size: AppTokens.badgeLarge,
              color: theme.colorScheme.primary,
            ),
          ),
          Text(
            l10n.teachingDoneTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium,
          ),
          Text(
            l10n.teachingDoneMessage(surah.nameIn(language)),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: AppTokens.spaceLarge),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: tall),
            onPressed: memorised
                ? null
                : () => unawaited(
                    ref
                        .read(teachingProvider.notifier)
                        .setMemorised(surah.number, memorised: true),
                  ),
            icon: Icon(
              memorised ? Icons.check_rounded : Icons.star_outline_rounded,
            ),
            label: Text(
              memorised ? l10n.teachingMemorised : l10n.teachingDoneMemorised,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: tall),
            onPressed: () => Navigator.of(context).pop(_Then.again),
            icon: const Icon(Icons.replay_rounded),
            label: Text(l10n.teachingDoneAgain),
          ),
          if (following case final next?) ...[
            const SizedBox(height: AppTokens.spaceSmall),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(minimumSize: tall),
              onPressed: () => Navigator.of(context).pop(_Then.following),
              icon: const Icon(Icons.arrow_forward_rounded),
              label: Text(
                l10n.teachingDoneNext(next.nameIn(language)),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The ayah being learnt, large, on an opaque card: Quran text, never under
/// glass. Two fingers change its size.
class _AyahCard extends ConsumerWidget {
  const _AyahCard({required this.text, required this.ayah});

  final QuranText text;
  final AyahRef ayah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = QuranColors.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final style = TextStyle(
      fontFamily: appQuranFont(text),
      fontSize:
          AppTokens.teachingAyahFontSize * ref.watch(readingFontScaleProvider),
      height: AppTokens.evidenceLineHeight,
      color: colors.ink,
    );
    return ReadingTextPinch(
      child: AppSurfaceCard(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppTokens.cardPadding,
          vertical: AppTokens.spaceLarge,
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The teacher says the basmala before a surah's first ayah.
              if (ayah.ayah == 1 && text.hasBasmala(ayah.surah))
                Text(
                  text.mushafBasmala,
                  textAlign: TextAlign.center,
                  style: style.copyWith(
                    fontSize: style.fontSize! * AppTokens.readingAsideScale,
                  ),
                ),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: text.mushaf(ayah)),
                    TextSpan(
                      text: switch (text.mark(ayah)) {
                        final String mark => ' $mark',
                        null => ' ﴿${digits(ayah.ayah)}﴾',
                      },
                      style: TextStyle(color: colors.ayahNumber),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
                style: style,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
