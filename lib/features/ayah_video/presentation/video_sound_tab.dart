import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_group_card.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../../core/widgets/app_switch_tile.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/text_size_slider.dart';
import '../../recitation/application/recitation_providers.dart';
import '../../recitation/data/reciters_catalogue.dart';
import '../../recitation/domain/qiraa.dart';
import '../../recitation/domain/reciter.dart';
import '../../recitation/presentation/reciter_chooser.dart';
import '../../settings/application/digits_provider.dart';
import '../application/ayah_video_providers.dart';
import '../application/video_editor.dart';
import '../application/video_matches.dart';
import '../domain/ayah_video.dart';
import '../domain/video_sound.dart';
import 'video_words.dart';

/// Chooses what is heard: the reading, who recites, and a sound of nature
/// under him.
class VideoSoundTab extends ConsumerWidget {
  /// Creates the tab of [start]'s [design].
  const VideoSoundTab({super.key, required this.start, required this.design});

  /// The editor.
  final VideoStart start;

  /// The video now.
  final AyahVideoDesign design;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final editor = ref.read(videoEditorProvider(start).notifier);
    final reciter = RecitersCatalogue.byId(design.reciterId)!;
    final hafs = ref
        .watch(
          videoHafsAyahsProvider((
            editionId: design.editionId,
            range: design.range,
          )),
        )
        .value;
    final offered = hafs == null
        ? null
        : RecitersCatalogue.byId(suggestionFor(hafs)?.reciterId ?? '');
    final fits = offered != null && offered.qiraaId == reciter.qiraaId
        ? offered
        : null;
    final stars = ref.watch(
      recitationPrefsProvider.select(
        (prefs) => prefs.value?.favouriteSheikhs ?? const <String>[],
      ),
    );
    final starred = [
      for (final sheikh in RecitersCatalogue.sheikhsOf(reciter.qiraaId))
        if (stars.contains(sheikh.id)) sheikh,
    ];
    void voice(Reciter chosen) =>
        editor.change((d) => d.copyWith(reciterId: chosen.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTileCard(
          key: const ValueKey('videoReciter'),
          icon: Icons.record_voice_over_outlined,
          title: reciter.name(l10n.localeName),
          subtitle: l10n.videoReciter,
          trailing: const Icon(Icons.keyboard_arrow_down_rounded),
          onTap: () async {
            final chosen = await AppSheet.showFilling<Reciter>(
              context: context,
              builder: (context, scroll) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppSheetDragArea(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppTokens.gutterCompact,
                      ),
                      child: AppSheetTitle(
                        l10n.videoReciterPick,
                        icon: Icons.record_voice_over_outlined,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ReciterChooser(
                      scroll: scroll,
                      sheikhs: RecitersCatalogue.sheikhsOf(reciter.qiraaId),
                      chosenId: reciter.id,
                      onPick: Navigator.of(context).pop,
                    ),
                  ),
                ],
              ),
            );
            if (chosen != null) voice(chosen);
          },
        ),
        // The starred ones in one press, without opening the list.
        if (starred.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              top: AppTokens.spaceSmall,
            ),
            child: Wrap(
              spacing: AppTokens.spaceSmall,
              runSpacing: AppTokens.spaceSmall,
              children: [
                for (final sheikh in starred)
                  ChoiceChip(
                    key: ValueKey('videoStarred-${sheikh.id}'),
                    avatar: const Icon(Icons.star_rounded),
                    showCheckmark: false,
                    label: Text(sheikh.name(l10n.localeName)),
                    selected: sheikh.id == reciter.sheikhId,
                    onSelected: (_) {
                      if (sheikh.id == reciter.sheikhId) return;
                      voice(RecitersCatalogue.recitationsOf(sheikh.id).first);
                    },
                  ),
              ],
            ),
          ),
        if (fits != null && fits.id != reciter.id)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('videoVoiceFits'),
              onPressed: () => voice(fits),
              icon: const Icon(Icons.auto_awesome_outlined),
              label: Text(l10n.videoVoiceFits(fits.name(l10n.localeName))),
            ),
          ),
        const SizedBox(height: AppTokens.spaceSmall),
        AppSelectField<String>(
          label: l10n.videoReading,
          options: [
            for (final qiraa in Qiraa.all)
              AppSelectOption(
                value: qiraa.editionId,
                label: qiraa.name(l10n.localeName),
              ),
          ],
          value: design.editionId,
          onChanged: editor.read,
        ),
        const SizedBox(height: AppTokens.spaceLarge),
        // A film of the person's own may have something worth hearing.
        if (design.scene case OwnScene(:final clips)
            when clips.any((clip) => !clip.isImage)) ...[
          const SizedBox(height: AppTokens.spaceLarge),
          Text(
            l10n.videoFilmSound,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Row(
            children: [
              const Icon(Icons.volume_off_outlined, size: 20),
              Expanded(
                child: Slider.adaptive(
                  key: const ValueKey('videoFilmSound'),
                  value: design.filmSound,
                  divisions: 10,
                  onChanged: (level) =>
                      editor.change((d) => d.copyWith(filmSound: level)),
                ),
              ),
              const Icon(Icons.volume_up_outlined, size: 20),
            ],
          ),
          Text(
            l10n.videoFilmSoundHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        _Nature(start: start, design: design),
      ],
    );
  }
}

/// Turns the sounds of nature on, chooses among them, and says how loud each
/// is.
class _Nature extends ConsumerStatefulWidget {
  const _Nature({required this.start, required this.design});

  final VideoStart start;
  final AyahVideoDesign design;

  @override
  ConsumerState<_Nature> createState() => _NatureState();
}

class _NatureState extends ConsumerState<_Nature> {
  /// On with nothing chosen yet: what is shown may have no sound of its own.
  bool _open = false;

  void _hear(Map<VideoSound, double> sounds) => ref
      .read(videoEditorProvider(widget.start).notifier)
      .change((d) => d.copyWith(sounds: sounds));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sounds = widget.design.sounds;
    final own = soundsOfScene(
      widget.design.scene,
      ref.watch(videoBackgroundsProvider).value ?? const [],
    );
    final others = [
      for (final sound in VideoSound.values)
        if (!own.contains(sound)) sound,
    ];
    final on = _open || sounds.isNotEmpty;
    Widget choices(List<VideoSound> offered) => Wrap(
      spacing: AppTokens.spaceSmall,
      runSpacing: AppTokens.spaceSmall,
      children: [
        for (final sound in offered)
          FilterChip(
            key: ValueKey('videoSound-${sound.name}'),
            label: Text(context.soundName(sound)),
            selected: sounds.containsKey(sound),
            onSelected: (chosen) {
              _open = true;
              _hear({
                for (final MapEntry(:key, :value) in sounds.entries)
                  if (key != sound) key: value,
                if (chosen) sound: VideoSound.firstLevel,
              });
            },
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppGroupCard(
          children: [
            AppSwitchTile(
              key: const ValueKey('videoNature'),
              value: on,
              title: l10n.videoNature,
              subtitle: l10n.videoNatureHint,
              onChanged: (on) {
                setState(() => _open = on);
                _hear(
                  on ? {?own.firstOrNull: VideoSound.firstLevel} : const {},
                );
              },
            ),
          ],
        ),
        if (on) ...[
          if (own.isNotEmpty) ...[
            const SizedBox(height: AppTokens.spaceMedium),
            AppSectionHeader(title: l10n.videoSoundsFit),
            choices(own),
          ],
          const SizedBox(height: AppTokens.spaceMedium),
          AppSectionHeader(title: l10n.videoSoundsMore),
          choices(others),
          const SizedBox(height: AppTokens.spaceMedium),
          for (final MapEntry(key: sound, value: level) in sounds.entries)
            TextSizeSlider(
              lessIcon: Icons.volume_down_outlined,
              moreIcon: Icons.volume_up_outlined,
              key: ValueKey('videoLevel-${sound.name}'),
              title: context.soundName(sound),
              value: level,
              min: .1,
              max: 1,
              formatDigits: ref.watch(displayDigitsFormatterProvider),
              onChangeEnd: (level) => _hear({...sounds, sound: level}),
            ),
        ],
      ],
    );
  }
}
