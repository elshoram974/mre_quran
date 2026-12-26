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
import '../../../core/widgets/app_tile_card.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/downloads_providers.dart';
import '../domain/reciter.dart';
import 'download_flow.dart';

/// One run's download, told where the run is: the button that starts it, then
/// a ring filling as it comes (a tap pauses, another goes on), then a mark
/// that it is on the phone. With a [title] it is a whole row, tapped anywhere.
class SpanDownloadButton extends ConsumerWidget {
  /// Creates the button of [from]..[to] said by [reciter]; [name] is what the
  /// run is called to a screen reader.
  const SpanDownloadButton({
    super.key,
    required this.reciter,
    required this.from,
    required this.to,
    required this.name,
    this.title,
  });

  /// Who says the run.
  final Reciter reciter;

  /// Its first ayah (Hafs numbering).
  final AyahRef from;

  /// Its last ayah.
  final AyahRef to;

  /// What it is called.
  final String name;

  /// The row's words, or null for the button alone.
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final key = (reciterId: reciter.id, from: from, to: to);
    if (ref.watch(spanSavedProvider(key))) {
      final mark = SizedBox.square(
        dimension: AppTokens.minTarget,
        child: Icon(
          Icons.offline_pin_rounded,
          semanticLabel: l10n.dlSaved,
          color: Theme.of(context).colorScheme.primary,
        ),
      );
      return title == null
          ? mark
          : AppTileCard(title: l10n.dlSaved, trailing: mark);
    }
    if (!ref.watch(featuresProvider).has(AppFeature.recitationDownloads)) {
      return const SizedBox.shrink();
    }
    final download = ref.watch(spanDownloadProvider(key));
    final style = IconButton.styleFrom(
      minimumSize: const Size.square(AppTokens.minTarget),
    );
    Widget control(String label, VoidCallback act, Widget icon) => title == null
        ? IconButton(tooltip: label, style: style, onPressed: act, icon: icon)
        // The row is the button; the icon only shows where the download is.
        : AppTileCard(
            title: title!,
            trailing: SizedBox.square(
              dimension: AppTokens.minTarget,
              child: Center(child: icon),
            ),
            onTap: act,
          );
    // Nothing asked, or all of it came and the files are still being counted.
    if (download == null || download.status == DownloadStatus.saved) {
      return control(
        l10n.dlDownloadName(name),
        () => unawaited(
          startDownload(context, ProviderScope.containerOf(context), [
            (reciter: reciter, span: (from: from, to: to)),
          ], announce: false),
        ),
        const Icon(Icons.download_rounded),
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
            DownloadStatus.failed || DownloadStatus.noSpace => (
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
      child: control(
        label,
        act,
        AppProgressRing(value: download.fraction, child: Icon(icon)),
      ),
    );
  }
}
