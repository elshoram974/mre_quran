import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_stepper.dart';
import '../../mushaf/application/svg_page_providers.dart';
import '../../mushaf/domain/mushaf_edition.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/recitation_controller.dart';
import 'listen_choices.dart';
import 'listen_options.dart';
import 'listen_repeat.dart';

/// Opens the «play a passage» sheet of [surah]: from which ayah to which, how
/// many times, and one big button.
Future<void> showListenRangeSheet(BuildContext context, Surah surah) =>
    AppSheet.show<void>(
      context: context,
      builder: (_) => ListenRangeSheet(surah: surah),
    );

/// Choose a passage of [surah] (Hafs numbering, the clips' own) and play it.
///
/// It starts as the whole surah, played once. The two ends cannot cross: the
/// first ayah never passes the last, and both stay inside the surah.
class ListenRangeSheet extends ConsumerStatefulWidget {
  /// Creates the sheet.
  const ListenRangeSheet({super.key, required this.surah});

  /// The surah.
  final Surah surah;

  @override
  ConsumerState<ListenRangeSheet> createState() => _ListenRangeSheetState();
}

class _ListenRangeSheetState extends ConsumerState<ListenRangeSheet> {
  late int _from = 1;
  late int _to = widget.surah.ayahCount;
  late ListenRepeat _times = ref.read(listenPassageRepeatProvider);

  int get _count => widget.surah.ayahCount;

  void _setFrom(int v) => setState(() {
    _from = v.clamp(1, _count);
    if (_to < _from) _to = _from;
  });

  void _setTo(int v) => setState(() {
    _to = v.clamp(1, _count);
    if (_from > _to) _from = _to;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final display = ref.watch(displayDigitsFormatterProvider);
    final name = widget.surah.nameIn(
      Localizations.localeOf(context).languageCode,
    );
    final length = _to - _from + 1;
    final where = _from == _to
        ? l10n.listenRangeAyah(digits(_from))
        : l10n.listenRangeAyahs(digits(_from), digits(_to));
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        0,
        AppTokens.gutterCompact,
        AppTokens.spaceLarge,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.listenFromAyahTitle(name),
              style: theme.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          AppStepper(
            label: l10n.listenRangeFrom(digits(_from)),
            decreaseLabel: l10n.listenFromAyahPrevious,
            increaseLabel: l10n.listenFromAyahNext,
            onDecrease: _from > 1 ? () => _setFrom(_from - 1) : null,
            onIncrease: _from < _count ? () => _setFrom(_from + 1) : null,
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          AppStepper(
            label: l10n.listenRangeTo(digits(_to)),
            decreaseLabel: l10n.listenFromAyahPrevious,
            increaseLabel: l10n.listenFromAyahNext,
            onDecrease: _to > 1 ? () => _setTo(_to - 1) : null,
            onIncrease: _to < _count ? () => _setTo(_to + 1) : null,
          ),
          if (_count > 1)
            RangeSlider(
              min: 1,
              max: _count.toDouble(),
              divisions: _count - 1,
              values: RangeValues(_from.toDouble(), _to.toDouble()),
              labels: RangeLabels(digits(_from), digits(_to)),
              onChanged: (v) => setState(() {
                _from = v.start.round();
                _to = v.end.round();
              }),
            ),
          if (ref.watch(printedEditionProvider).id != MushafEditions.hafs.id)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                top: AppTokens.spaceSmall,
              ),
              child: Text(
                l10n.listenRangeHafsNote,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          Semantics(
            liveRegion: true,
            child: Text(
              '${l10n.ayahCount(length, digits(length))} · $where',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          Text(l10n.listenRepeatPassage, style: theme.textTheme.labelLarge),
          const SizedBox(height: AppTokens.spaceSmall),
          ListenChoices<ListenRepeat>(
            value: _times,
            onChanged: (v) => setState(() => _times = v),
            choices: [
              for (final r in ListenRepeat.queueChoices)
                r.choice(l10n, display),
            ],
          ),
          const SizedBox(height: AppTokens.spaceLarge),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(AppTokens.playButton),
            ),
            onPressed: () {
              final controller = ref.read(
                recitationControllerProvider.notifier,
              );
              Navigator.of(context).pop();
              ref.read(listenPassageRepeatProvider.notifier).choose(_times);
              controller.playRange(
                surah: widget.surah.number,
                fromAyah: _from,
                toAyah: _to,
                repeat: _times.queueCount,
              );
            },
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(l10n.listenFromAyahStart),
          ),
        ],
      ),
    );
  }
}
