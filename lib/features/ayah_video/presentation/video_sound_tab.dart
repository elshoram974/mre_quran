import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/text_size_slider.dart';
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
    void voice(Reciter chosen) =>
        editor.change((d) => d.copyWith(reciterId: chosen.id));
    // The sound of what is shown comes first.
    final own = switch (design.scene) {
      OfferedScene(:final id) =>
        (ref.watch(videoBackgroundsProvider).value ?? const [])
            .where((b) => b.id == id)
            .map(VideoSound.of)
            .firstOrNull,
      OwnScene() => null,
    };
    final sounds = [?own, ...VideoSound.values.where((sound) => sound != own)];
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
        AppSectionHeader(
          title: l10n.videoNature,
          subtitle: l10n.videoNatureHint,
        ),
        Wrap(
          spacing: AppTokens.spaceSmall,
          runSpacing: AppTokens.spaceSmall,
          children: [
            for (final sound in [null, ...sounds])
              ChoiceChip(
                label: Text(
                  sound == null
                      ? l10n.videoSoundNone
                      : context.soundName(sound),
                ),
                selected: design.sound == sound,
                onSelected: (_) =>
                    editor.change((d) => d.copyWith(sound: () => sound)),
              ),
          ],
        ),
        if (design.sound != null)
          TextSizeSlider(
            title: l10n.videoSoundLevel,
            value: design.soundLevel,
            min: .1,
            max: 1,
            formatDigits: ref.watch(displayDigitsFormatterProvider),
            onChangeEnd: (level) =>
                editor.change((d) => d.copyWith(soundLevel: level)),
          ),
      ],
    );
  }
}
