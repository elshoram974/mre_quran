import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_stepper.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/listen_providers.dart';
import '../application/recitation_controller.dart';
import '../application/recitation_providers.dart';
import '../../../core/widgets/app_tile_card.dart';

/// One surah of the Listen list. A tap plays it at once; the button at its end
/// (and a long press) starts it from an ayah. When every ayah is saved on the
/// phone a check says so; some, a small line.
class ListenSurahTile extends ConsumerWidget {
  /// Creates the row of [surah].
  const ListenSurahTile({super.key, required this.surah});

  /// The surah.
  final Surah surah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final digits = ref.watch(digitsFormatterProvider);
    final name = surah.nameIn(language);
    final reciterId = ref.watch(currentReciterProvider.select((r) => r.id));
    final saved = ref.watch(
      savedSurahProvider((reciterId: reciterId, surah: surah.number)),
    );
    final count = l10n.ayahCount(surah.ayahCount, digits(surah.ayahCount));
    final subtitle = saved == SurahSaved.partial
        ? '$count · ${l10n.listenSavedPartial}'
        : count;
    void play() =>
        ref.read(recitationControllerProvider.notifier).playSurah(surah.number);
    void fromAyah() => _showAyahChooser(context, surah);
    return Semantics(
      container: true,
      hint: l10n.listenPlaySurah(name),
      customSemanticsActions: {
        CustomSemanticsAction(label: l10n.listenFromAyah): fromAyah,
      },
      child: GestureDetector(
        onLongPress: fromAyah,
        child: AppTileCard(
          title: name,
          subtitle: subtitle,
          leading: AppIconBadge.text(digits(surah.number)),
          onTap: play,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (saved == SurahSaved.full)
                Icon(
                  Icons.check_circle_rounded,
                  semanticLabel: l10n.listenSavedFull,
                  color: theme.colorScheme.primary,
                ),
              IconButton(
                tooltip: l10n.listenFromAyah,
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(AppTokens.minTarget),
                ),
                onPressed: fromAyah,
                icon: const Icon(Icons.more_horiz_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showAyahChooser(BuildContext context, Surah surah) =>
    AppSheet.show<void>(
      context: context,
      builder: (_) => _AyahChooser(surah: surah),
    );

/// A small chooser of the ayah to start [surah] from.
class _AyahChooser extends ConsumerStatefulWidget {
  const _AyahChooser({required this.surah});

  final Surah surah;

  @override
  ConsumerState<_AyahChooser> createState() => _AyahChooserState();
}

class _AyahChooserState extends ConsumerState<_AyahChooser> {
  int _ayah = 1;

  void _set(int ayah) =>
      setState(() => _ayah = ayah.clamp(1, widget.surah.ayahCount));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final surah = widget.surah;
    final name = surah.nameIn(Localizations.localeOf(context).languageCode);
    final label = l10n.listenFromAyahNumber(
      digits(_ayah),
      digits(surah.ayahCount),
    );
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
            label: label,
            decreaseLabel: l10n.listenFromAyahPrevious,
            increaseLabel: l10n.listenFromAyahNext,
            onDecrease: _ayah > 1 ? () => _set(_ayah - 1) : null,
            onIncrease: _ayah < surah.ayahCount ? () => _set(_ayah + 1) : null,
          ),
          if (surah.ayahCount > 1)
            Slider(
              min: 1,
              max: surah.ayahCount.toDouble(),
              divisions: surah.ayahCount - 1,
              value: _ayah.toDouble(),
              label: digits(_ayah),
              semanticFormatterCallback: (v) => digits(v.round()),
              onChanged: (v) => _set(v.round()),
            ),
          const SizedBox(height: AppTokens.spaceMedium),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(AppTokens.playButton),
            ),
            onPressed: () {
              final controller = ref.read(
                recitationControllerProvider.notifier,
              );
              Navigator.of(context).pop();
              controller.playSurahFromAyah(surah.number, _ayah);
            },
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(l10n.listenFromAyahStart),
          ),
        ],
      ),
    );
  }
}
