import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/quran_colors.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../../../core/widgets/app_switch_tile.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/keep_screen_awake.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/application/quran_text_providers.dart';
import '../../quran_text/domain/quran_text.dart';
import '../../recitation/application/recitation_controller.dart';
import '../../recitation/data/reciters_catalogue.dart';
import '../../recitation/presentation/span_download_button.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/application/reading_font_scale_provider.dart';
import '../../settings/presentation/reading_text_pinch.dart';
import '../application/teaching_providers.dart';
import '../domain/teaching.dart';

/// Where a lesson is in the player: the ayah heard and whether it sounds.
typedef _Lesson = ({int ayah, RecitationStatus status});

/// One surah's lesson: the ayah being learnt, large, and its teacher.
///
/// Playing goes from the shown ayah to the end of the surah, each ayah as many
/// times as chosen; the shown ayah follows what is heard.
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

  _Lesson? _lessonOf(RecitationState state) {
    final item = state.item;
    if (item == null ||
        item.surah != widget.surah ||
        !Teacher.values.any((t) => t.reciterId == item.reciter.id)) {
      return null;
    }
    return (ayah: item.ayah, status: state.status);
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
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final digits = ref.watch(digitsFormatterProvider);
    final text = ref.watch(quranTextProvider);
    final saved = ref.watch(teachingProvider).value;
    final progress = saved ?? const TeachingProgress();
    final surah = text.value?.metadata.surah(widget.surah);
    final lesson = ref.watch(recitationControllerProvider.select(_lessonOf));
    if (lesson != null) _ayah = lesson.ayah;
    // A surah heard to its end starts over at the next play.
    ref.listen(recitationControllerProvider.select(_lessonOf), (before, after) {
      if (after == null && before != null && before.ayah == surah?.ayahCount) {
        setState(() => _ayah = 1);
      }
    });
    final sounding =
        lesson?.status == RecitationStatus.playing ||
        lesson?.status == RecitationStatus.loading;

    /// Shows [ayah]; a lesson under way goes on from it.
    void goTo(Surah surah, int ayah) {
      setState(() => _ayah = ayah);
      if (lesson != null) unawaited(_play(surah, ayah, progress));
    }

    /// Keeps a new choice; a lesson under way is heard by it from here.
    void choose(Surah surah, TeachingProgress next) {
      if (lesson != null) unawaited(_play(surah, _ayah, next));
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
              child: ContentContainer(
                maxWidth: AppTokens.readingMaxWidth,
                child: ListView(
                  padding: pagePadding(context),
                  children: [
                    _AyahCard(
                      text: text.requireValue,
                      ayah: AyahRef(surah.number, _ayah),
                    ),
                    const SizedBox(height: AppTokens.spaceMedium),
                    Row(
                      children: [
                        IconButton.filledTonal(
                          tooltip: l10n.previousAyah,
                          onPressed: _ayah > 1
                              ? () => goTo(surah, _ayah - 1)
                              : null,
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        Expanded(
                          child: Text(
                            l10n.teachingAyahOf(
                              digits(_ayah),
                              digits(surah.ayahCount),
                            ),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: l10n.nextAyah,
                          onPressed: _ayah < surah.ayahCount
                              ? () => goTo(surah, _ayah + 1)
                              : null,
                          icon: const Icon(Icons.arrow_forward_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.spaceMedium),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(
                          AppTokens.badgeLarge,
                        ),
                        textStyle: Theme.of(context).textTheme.titleLarge,
                      ),
                      onPressed: saved == null
                          ? null
                          : () {
                              final player = ref.read(
                                recitationControllerProvider.notifier,
                              );
                              if (lesson == null) {
                                unawaited(_play(surah, _ayah, progress));
                              } else if (sounding) {
                                unawaited(player.pause());
                              } else {
                                unawaited(player.resume());
                              }
                            },
                      icon: Icon(
                        sounding
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(
                        sounding ? l10n.teachingPause : l10n.teachingPlay,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _ayah > 1 ? () => goTo(surah, 1) : null,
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
                          ref.read(teachingProvider.notifier).setRepeat(times),
                        );
                        choose(surah, progress.copyWith(repeat: times));
                      },
                    ),
                    const SizedBox(height: AppTokens.spaceLarge),
                    AppSectionHeader(title: l10n.teachingTeacherTitle),
                    AppSegmentedControl<Teacher>(
                      segments: {
                        Teacher.withChildren: l10n.teachingTeacherChildren,
                        Teacher.withPause: l10n.teachingTeacherPause,
                      },
                      value: progress.teacher,
                      onChanged: (teacher) {
                        unawaited(
                          ref
                              .read(teachingProvider.notifier)
                              .setTeacher(teacher),
                        );
                        choose(surah, progress.copyWith(teacher: teacher));
                      },
                    ),
                    const SizedBox(height: AppTokens.spaceSmall),
                    Text(switch (progress.teacher) {
                      Teacher.withChildren => l10n.teachingTeacherChildrenNote,
                      Teacher.withPause => l10n.teachingTeacherPauseNote,
                    }, style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: AppTokens.spaceLarge),
                    AppSwitchTile(
                      icon: Icons.star_outline_rounded,
                      title: l10n.teachingMarkMemorised,
                      value: progress.memorised.contains(surah.number),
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
                      AppTileCard(
                        title: l10n.teachingOffline,
                        trailing: SpanDownloadButton(
                          reciter: RecitersCatalogue.byId(
                            progress.teacher.reciterId,
                          )!,
                          from: AyahRef(surah.number, 1),
                          to: AyahRef(surah.number, surah.ayahCount),
                          name: surah.nameIn(language),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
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
