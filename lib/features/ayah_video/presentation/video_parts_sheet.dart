import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../settings/application/digits_provider.dart';
import '../application/video_parts.dart';
import '../domain/video_timeline.dart';

/// The parts the person asked for, and whether to save them or share them.
typedef VideoPartsAsked = ({List<VideoPart> parts, bool save});

/// Asks how long a part of [timeline]'s video may be; null when closed.
Future<VideoPartsAsked?> showVideoPartsSheet(
  BuildContext context,
  VideoTimeline timeline,
) => AppSheet.show<VideoPartsAsked>(
  context: context,
  builder: (_) => _PartsSheet(timeline),
);

class _PartsSheet extends ConsumerStatefulWidget {
  const _PartsSheet(this.timeline);

  final VideoTimeline timeline;

  @override
  ConsumerState<_PartsSheet> createState() => _PartsSheetState();
}

class _PartsSheetState extends ConsumerState<_PartsSheet> {
  /// Thirty seconds, what a status takes, to begin with.
  late int _seconds = widget.timeline.totalMs > 30000 ? 30 : 15;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(displayDigitsFormatterProvider);
    final parts = videoParts(widget.timeline, _seconds * 1000);
    void done({required bool save}) =>
        Navigator.of(context).pop((parts: parts, save: save));
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppTokens.gutterCompact,
        vertical: AppTokens.spaceMedium,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTokens.spaceMedium,
        children: [
          AppSheetTitle(l10n.videoSplitTitle, icon: Icons.linear_scale_rounded),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppTokens.spaceSmall,
            runSpacing: AppTokens.spaceSmall,
            children: [
              for (final seconds in videoPartSeconds)
                if (seconds * 1000 < widget.timeline.totalMs)
                  ChoiceChip(
                    key: ValueKey('videoPart-$seconds'),
                    label: Text(l10n.videoSplitSeconds(digits('$seconds'))),
                    selected: seconds == _seconds,
                    onSelected: (_) => setState(() => _seconds = seconds),
                  ),
            ],
          ),
          Text(
            l10n.videoSplitCount(parts.length, digits('${parts.length}')),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall,
          ),
          FilledButton.icon(
            key: const ValueKey('videoSplitShare'),
            onPressed: () => done(save: false),
            icon: const Icon(Icons.ios_share_outlined),
            label: Text(l10n.videoSplitShare),
          ),
          TextButton.icon(
            key: const ValueKey('videoSplitSave'),
            onPressed: () => done(save: true),
            icon: const Icon(Icons.download_outlined),
            label: Text(l10n.videoSplitSave),
          ),
        ],
      ),
    );
  }
}
