import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_progress_ring.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/downloads_providers.dart';
import '../domain/reciter.dart';
import 'download_flow.dart';

/// One run's download, told where the run is: the button that starts it, then
/// a ring filling as it comes (a tap pauses, another goes on), then a mark
/// that it is on the phone.
class SpanDownloadButton extends ConsumerWidget {
  /// Creates the button of [from]..[to] said by [reciter]; [name] is what the
  /// run is called to a screen reader.
  const SpanDownloadButton({
    super.key,
    required this.reciter,
    required this.from,
    required this.to,
    required this.name,
  });

  /// Who says the run.
  final Reciter reciter;

  /// Its first ayah (Hafs numbering).
  final AyahRef from;

  /// Its last ayah.
  final AyahRef to;

  /// What it is called.
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final key = (reciterId: reciter.id, from: from, to: to);
    if (ref.watch(spanSavedProvider(key))) {
      return SizedBox.square(
        dimension: AppTokens.minTarget,
        child: Icon(
          Icons.offline_pin_rounded,
          semanticLabel: l10n.dlSaved,
          color: Theme.of(context).colorScheme.primary,
        ),
      );
    }
    if (!ref.watch(featuresProvider).has(AppFeature.recitationDownloads)) {
      return const SizedBox.shrink();
    }
    final download = ref.watch(spanDownloadProvider(key));
    final style = IconButton.styleFrom(
      minimumSize: const Size.square(AppTokens.minTarget),
    );
    // Nothing asked, or all of it came and the files are still being counted.
    if (download == null || download.status == DownloadStatus.saved) {
      return IconButton(
        tooltip: l10n.dlDownloadName(name),
        style: style,
        onPressed: () => unawaited(
          startDownload(context, ProviderScope.containerOf(context), [
            (reciter: reciter, span: (from: from, to: to)),
          ], announce: false),
        ),
        icon: const Icon(Icons.download_rounded),
      );
    }
    final digits = ref.watch(displayDigitsFormatterProvider);
    final notifier = ref.read(downloadsProvider.notifier);
    final (String label, IconData icon, VoidCallback act) = !download.exact
        ? (
            l10n.dlPartOfName(name),
            download.status == DownloadStatus.downloading
                ? Icons.download_rounded
                : Icons.hourglass_top_rounded,
            () =>
                GoRouter.maybeOf(context)?.push(AppRoute.listenDownloads.path),
          )
        : switch (download.status) {
            DownloadStatus.paused => (
              l10n.dlResumeName(name),
              Icons.play_arrow_rounded,
              () => unawaited(notifier.resume(download.entryId)),
            ),
            DownloadStatus.failed => (
              l10n.dlResumeName(name),
              Icons.refresh_rounded,
              () => unawaited(notifier.resume(download.entryId)),
            ),
            DownloadStatus.waiting => (
              l10n.dlPauseName(name),
              Icons.hourglass_top_rounded,
              () => unawaited(notifier.pause(download.entryId)),
            ),
            DownloadStatus.downloading || DownloadStatus.saved => (
              l10n.dlPauseName(name),
              Icons.pause_rounded,
              () => unawaited(notifier.pause(download.entryId)),
            ),
          };
    return Semantics(
      value: download.exact
          ? '${digits('${(download.fraction * 100).floor()}')}٪'
          : null,
      child: IconButton(
        tooltip: label,
        style: style,
        onPressed: act,
        icon: AppProgressRing(value: download.fraction, child: Icon(icon)),
      ),
    );
  }
}
