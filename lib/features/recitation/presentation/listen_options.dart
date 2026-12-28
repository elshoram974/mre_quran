import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../settings/application/digits_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/recitation_controller.dart';
import '../application/recitation_providers.dart';
import '../domain/recitation_prefs.dart';
import 'listen_choices.dart';
import 'listen_repeat.dart';

/// How the next passage played from the Listen tab repeats, while nothing
/// plays. It is the page's own, for the next range only: a queue that plays
/// has its own count in the controller, and this does not change it.
final listenPassageRepeatProvider =
    NotifierProvider<ListenPassageRepeat, ListenRepeat>(
      ListenPassageRepeat.new,
    );

/// Holds the [listenPassageRepeatProvider] choice.
class ListenPassageRepeat extends Notifier<ListenRepeat> {
  @override
  ListenRepeat build() => const ListenRepeat.times(1);

  /// Chooses [repeat] for the next passage.
  void choose(ListenRepeat repeat) => state = repeat;
}

/// The passage repeat shown: the active queue's own, else the page's choice
/// for the next one.
ListenRepeat listenShownQueueRepeat(WidgetRef ref) {
  final active = ref.watch(
    recitationControllerProvider.select(
      (s) => s.isActive ? s.repeatQueue : null,
    ),
  );
  final next = ref.watch(listenPassageRepeatProvider);
  return active == null ? next : ListenRepeat.ofQueue(active);
}

/// Speeds offered.
const List<double> listenSpeeds = <double>[0.5, 0.75, 1, 1.25, 1.5, 2];

/// Three buttons that show, and open the choice of, how each ayah repeats,
/// how the whole passage repeats and how fast it plays. They show the saved
/// choices when nothing plays, and what is set applies to the next play.
class ListenOptionsRow extends ConsumerWidget {
  /// Creates the row.
  const ListenOptionsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final each = ref.watch(
      recitationControllerProvider.select(
        (s) => s.isActive ? s.repeatEach : null,
      ),
    );
    final savedEach = ref.watch(
      recitationPrefsProvider.select(
        (p) => p.value?.repeat ?? RecitationPrefs.defaultRepeat,
      ),
    );
    final queue = listenShownQueueRepeat(ref);
    final speed = ref.watch(
      recitationPrefsProvider.select(
        (p) => p.value?.speed ?? RecitationPrefs.defaultSpeed,
      ),
    );
    final eachWords = ListenRepeat.ofEach(each ?? savedEach)
        .choice(l10n, digits);
    final queueWords = queue.choice(l10n, digits);
    return Wrap(
      spacing: AppTokens.spaceSmall,
      runSpacing: AppTokens.spaceSmall,
      children: [
        _OptionButton(
          icon: Icons.repeat_one_rounded,
          title: l10n.listenRepeatAyah,
          value: eachWords.label,
          onTap: () => _chooseEach(context),
        ),
        _OptionButton(
          icon: Icons.repeat_rounded,
          title: _queueRepeatTitle(ref, l10n),
          value: queueWords.label,
          onTap: () => _chooseQueue(context),
        ),
        _OptionButton(
          icon: Icons.speed_rounded,
          title: l10n.listenSpeed,
          value: l10n.recBarSpeedValue(digits(_plain(speed))),
          onTap: () => _chooseSpeed(context),
        ),
      ],
    );
  }

  static String _plain(double v) =>
      v == v.roundToDouble() ? '${v.round()}' : '$v';

  void _chooseEach(BuildContext context) =>
      AppSheet.show<void>(context: context, builder: (_) => const _EachSheet());

  void _chooseQueue(BuildContext context) => showQueueRepeatSheet(context);

  void _chooseSpeed(BuildContext context) => AppSheet.show<void>(
    context: context,
    builder: (_) => const _SpeedSheet(),
  );
}

/// What the queue's repeat repeats: the playlist being played, or a passage.
String _queueRepeatTitle(WidgetRef ref, AppLocalizations l10n) =>
    ref.watch(
      recitationControllerProvider.select((s) => s.queue.playlistId != null),
    )
    ? l10n.playlistRepeatTitle
    : l10n.listenRepeatPassage;

/// Opens the choice of how many times over the queue is played.
Future<void> showQueueRepeatSheet(BuildContext context) =>
    AppSheet.show<void>(context: context, builder: (_) => const _QueueSheet());

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: title,
    value: value,
    excludeSemantics: true,
    onTap: onTap,
    child: OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(AppTokens.minTarget, AppTokens.minTarget),
      ),
      onPressed: onTap,
      icon: Icon(icon),
      label: Text('$title · $value'),
    ),
  );
}

/// A sheet's frame: a title and what is chosen under it.
class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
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
        AppSheetTitle(title, icon: Icons.headphones_outlined),
        const SizedBox(height: AppTokens.spaceMedium),
        child,
      ],
    ),
  );
}

class _EachSheet extends ConsumerWidget {
  const _EachSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final saved = ref.watch(
      recitationPrefsProvider.select((p) => p.value?.repeat ?? 1),
    );
    final shown = ref.watch(
      recitationControllerProvider.select(
        (s) => s.isActive ? s.repeatEach : saved,
      ),
    );
    return _SheetFrame(
      title: l10n.listenRepeatAyah,
      child: ListenChoices<ListenRepeat>(
        value: ListenRepeat.ofEach(shown),
        onChanged: (r) => ref
            .read(recitationControllerProvider.notifier)
            .setRepeat(r.eachCount),
        choices: [
          for (final r in ListenRepeat.eachChoices) r.choice(l10n, digits),
        ],
      ),
    );
  }
}

class _QueueSheet extends ConsumerWidget {
  const _QueueSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final active = ref.watch(
      recitationControllerProvider.select((s) => s.isActive),
    );
    return _SheetFrame(
      title: _queueRepeatTitle(ref, l10n),
      child: ListenChoices<ListenRepeat>(
        value: listenShownQueueRepeat(ref),
        // A queue that plays has its own count; with none, the choice waits
        // for the next passage.
        onChanged: (r) => active
            ? ref
                  .read(recitationControllerProvider.notifier)
                  .setQueueRepeat(r.queueCount)
            : ref.read(listenPassageRepeatProvider.notifier).choose(r),
        choices: [
          for (final r in ListenRepeat.queueChoices) r.choice(l10n, digits),
        ],
      ),
    );
  }
}

class _SpeedSheet extends ConsumerWidget {
  const _SpeedSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final value = ref.watch(
      recitationPrefsProvider.select(
        (p) => p.value?.speed ?? RecitationPrefs.defaultSpeed,
      ),
    );
    return _SheetFrame(
      title: l10n.listenSpeed,
      child: ListenChoices<double>(
        value: value,
        onChanged: ref.read(recitationControllerProvider.notifier).setSpeed,
        choices: [
          for (final s in listenSpeeds)
            (
              value: s,
              label: l10n.recBarSpeedValue(digits(ListenOptionsRow._plain(s))),
              spoken: l10n.recBarSpeedLabel(
                l10n.recBarSpeedValue(digits(ListenOptionsRow._plain(s))),
              ),
            ),
        ],
      ),
    );
  }
}
