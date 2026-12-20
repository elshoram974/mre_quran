import '../../../core/widgets/app_snack_bar.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/application/settings_provider.dart';
import '../../settings/domain/app_settings.dart';
import '../application/mushaf_packs.dart';
import '../application/svg_page_providers.dart';
import '../application/saved_pages_provider.dart';
import '../data/pack_downloader.dart';
import 'saved_pages_summary.dart';

/// The settings section for reading the printed Mushaf without internet:
/// what is on the device, and a button to download, stop, or delete it. The
/// download runs in the background and shows a notification; each pack
/// collects what finished while the app was away when it comes back.
class OfflinePacksSection extends ConsumerWidget {
  /// Creates the section.
  const OfflinePacksSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(title: l10n.offlineMushaf),
        Text(
          l10n.offlineMushafIntro,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.printedVsTyped,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.packStorageInfo,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.offlinePickHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        for (final edition in ref.watch(availableEditionsProvider)) ...[
          const SizedBox(height: 12),
          PackTile(edition: edition),
        ],
      ],
    );
  }
}

/// One reading's printed Mushaf: what is on the device, its download, stop
/// and delete buttons, and whether the reader shows it. A tap chooses it
/// for reading.
class PackTile extends ConsumerWidget {
  /// Creates the tile of [edition].
  const PackTile({super.key, required this.edition});

  /// The reading this tile is for.
  final MushafEdition edition;

  Future<void> _download(BuildContext context, WidgetRef ref) =>
      downloadReading(context, ref, edition);

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final digits = ref.read(digitsFormatterProvider);
    final notifier = ref.read(mushafPackProvider(edition).notifier);
    final progress = ref.read(mushafPackProvider(edition)).value;
    if (progress == null) return;
    final megabytes = megabytesOf(progress.bytes);
    final confirmed = await AppSheet.show<bool>(
      context: context,
      builder: (sheet) => _DeleteWarning(
        title: l10n.packDeleteWarnTitle(edition.name(l10n.localeName)),
        body: l10n.packDeleteWarnBody(digits(progress.done), digits(megabytes)),
      ),
    );
    if (confirmed == true) await notifier.delete();
  }

  /// Carries on a paused or failed download from the pages that arrived,
  /// without asking again: the person already agreed to it.
  Future<void> _carryOn(BuildContext context, WidgetRef ref) =>
      startPack(context, edition);

  /// Asks before stopping a running download, saying what is kept.
  Future<void> _stop(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final digits = ref.read(digitsFormatterProvider);
    final notifier = ref.read(mushafPackProvider(edition).notifier);
    final progress = ref.read(mushafPackProvider(edition)).value;
    if (progress == null) return;
    final confirmed = await AppConfirmSheet.show(
      context: context,
      title: l10n.packStopTitle(edition.name(l10n.localeName)),
      message: l10n.packStopBody(
        digits(progress.done),
        digits(megabytesOf(progress.bytes)),
      ),
      confirmLabel: l10n.packStopConfirm,
      cancelLabel: l10n.packStopKeep,
    );
    if (confirmed) await notifier.cancel();
  }

  /// Makes this the reading the reader shows.
  void _use(WidgetRef ref) {
    final settings = ref.read(settingsProvider).value;
    if (settings == null) return;
    ref
        .read(settingsProvider.notifier)
        .save(settings.copyWith(mushafEdition: edition));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final digits = ref.watch(digitsFormatterProvider);
    final pack = ref.watch(mushafPackProvider(edition));
    final progress = pack.value;
    // The state could not be read: say so and offer another try, rather
    // than a card with nothing to press.
    final failed = progress == null && pack.hasError;
    final packed =
        ref.watch(svgManifestProvider(edition)).value?.packedBytes ?? 0;
    // One figure for the ring, the bar and the percent: the download and the
    // unpacking after it together while they run, the pages on the device
    // at rest.
    final shown = progress?.overall ?? 0;
    final percent = digits((shown * 100).floor());
    final installing = progress?.installing ?? false;
    final moving = installing || (progress?.active ?? false);
    // At rest, a reading partly on the phone is told in pages.
    final saved = ref.watch(savedPagesProvider(edition)).value;
    // Parts are unpacked while others still come down: the download speaks
    // until its last part has ended, so the words do not flick between the two.
    final subtitle = switch (progress) {
      null => failed ? l10n.packStateError : l10n.packChecking,
      PackProgress(waiting: true) => l10n.packWaitingState,
      PackProgress(active: true) =>
        packed > 0
            ? l10n.packDownloadingSize(percent, digits(megabytesOf(packed)))
            : l10n.packDownloading(percent),
      PackProgress(installing: true) => l10n.packInstallingProgress(percent),
      PackProgress(paused: true) => l10n.packPausedState(
        percent,
        digits(megabytesOf(progress.bytes)),
      ),
      PackProgress(failed: true, noInternet: true) => l10n.packNoInternetState(
        digits(megabytesOf(progress.bytes)),
      ),
      PackProgress(failed: true) => l10n.packFailedState(
        digits(megabytesOf(progress.bytes)),
      ),
      PackProgress(complete: true) =>
        '${l10n.packReady} · ${l10n.packOnDevice(digits(megabytesOf(progress.bytes)))}',
      PackProgress(partial: true)
          when saved != null && !saved.isEmpty && !saved.complete =>
        savedPagesText(l10n, digits, saved, withSize: true),
      PackProgress(partial: true) =>
        '${l10n.packPartial(percent)} · ${l10n.packOnDevice(digits(megabytesOf(progress.bytes)))}',
      _ => l10n.packNotDownloaded(digits(megabytesOf(packed))),
    };
    final Widget? action = switch (progress) {
      null when failed => TextButton(
        onPressed: () => ref.invalidate(mushafPackProvider(edition)),
        child: Text(l10n.retry),
      ),
      null => null,
      PackProgress(active: true) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            style: _roundTarget,
            tooltip: l10n.packPause,
            icon: const Icon(Icons.pause_rounded),
            onPressed: () =>
                ref.read(mushafPackProvider(edition).notifier).pause(),
          ),
          IconButton(
            style: _roundTarget,
            tooltip: l10n.packCancel,
            icon: const Icon(Icons.close_rounded),
            onPressed: () => _stop(context, ref),
          ),
        ],
      ),
      PackProgress(installing: true) => null,
      PackProgress(paused: true) || PackProgress(failed: true) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            style: _roundTarget,
            tooltip: l10n.packDelete,
            color: scheme.error,
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _delete(context, ref),
          ),
          FilledButton.tonal(
            onPressed: () => _carryOn(context, ref),
            child: Text(
              progress.failed && !progress.paused
                  ? l10n.retry
                  : l10n.packResume,
            ),
          ),
        ],
      ),
      PackProgress(complete: true) => TextButton(
        onPressed: () => _delete(context, ref),
        style: TextButton.styleFrom(foregroundColor: scheme.error),
        child: Text(l10n.packDelete),
      ),
      PackProgress(partial: true) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            style: _roundTarget,
            tooltip: l10n.packDelete,
            color: scheme.error,
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _delete(context, ref),
          ),
          FilledButton.tonal(
            onPressed: () => _download(context, ref),
            child: Text(l10n.packResume),
          ),
        ],
      ),
      _ => FilledButton.tonal(
        onPressed: () => _download(context, ref),
        child: Text(l10n.packDownload),
      ),
    };
    final showBar =
        progress != null && (moving || progress.paused || progress.failed);
    final still = MediaQuery.disableAnimationsOf(context);
    final inUse = ref.watch(printedEditionProvider) == edition;
    // At large text a worded button leaves the name no room beside it.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return AppCard(
      onTap: inUse ? null : () => _use(ref),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SavedPagesRing(edition: edition, progress: moving ? shown : null),
              const SizedBox(width: AppTokens.spaceMedium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      edition.name(l10n.localeName),
                      style: theme.textTheme.titleMedium,
                    ),
                    if (inUse)
                      Text(
                        l10n.editionInUse,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (!stacked) ?action,
            ],
          ),
          if (stacked && action != null)
            Align(alignment: AlignmentDirectional.centerEnd, child: action),
          if (showBar)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                top: AppTokens.spaceMedium,
                end: AppTokens.spaceSmall,
              ),
              // Unpacking before the first page lands, while the archive
              // itself is checked, runs free.
              child: LinearProgressIndicator(
                // Without motion the bar never runs free; it rests at zero.
                value: installing && shown <= 0 && !still ? null : shown,
                semanticsLabel: l10n.packProgressLabel(
                  edition.name(l10n.localeName),
                  subtitle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Keeps an icon button at the minimum touch target.
final ButtonStyle _roundTarget = IconButton.styleFrom(
  minimumSize: const Size.square(AppTokens.minTarget),
);

/// Hands the download of the whole of [edition] to the system, and says in a
/// snack bar when it waits for the internet, or could not start.
Future<void> startPack(BuildContext context, MushafEdition edition) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final text = packNotificationText(edition, l10n);
  final waiting = l10n.packQueued;
  final failed = l10n.packStartError;
  // Held before the waits: the widget that asked may be gone by the answer.
  final container = ProviderScope.containerOf(context, listen: false);
  final pack = mushafPackProvider(edition);
  try {
    // The pack's state must be read before it can start.
    await container.read(pack.future);
    await container
        .read(pack.notifier)
        .start(
          text,
          // Two lines, said while a sheet may be coming up: left longer.
          onWaiting: () => messenger?.showSnackBar(
            AppSnackBar(waiting, duration: AppTokens.snackBarLong),
          ),
        );
  } on Object {
    messenger?.showSnackBar(AppSnackBar(failed));
  }
}

/// Asks before downloading the whole of [edition], saying what it costs,
/// and starts the download in the background when the person agrees
/// ([startPack]).
Future<void> downloadReading(
  BuildContext context,
  WidgetRef ref,
  MushafEdition edition,
) async {
  final l10n = context.l10n;
  final digits = ref.read(digitsFormatterProvider);
  final container = ProviderScope.containerOf(context, listen: false);
  final megabytes = megabytesOf(
    (await container.read(svgManifestProvider(edition).future)).downloadBytes,
  );
  if (!context.mounted) return;
  final confirmed = await _confirm(
    context,
    title: l10n.packDownloadTitle(edition.name(l10n.localeName)),
    body: l10n.packDownloadBody(digits(megabytes)),
    action: l10n.packDownload,
  );
  if (confirmed != true || !context.mounted) return;
  await startPack(context, edition);
}

/// Asks to [action] before a long or lasting change; true when confirmed.
Future<bool?> _confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  bool destructive = false,
}) => AppSheet.show<bool>(
  context: context,
  builder: (sheet) {
    final theme = Theme.of(sheet);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 4, 24, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(body, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => Navigator.of(sheet).pop(true),
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.error,
                    foregroundColor: theme.colorScheme.onError,
                  )
                : null,
            child: Text(action),
          ),
          TextButton(
            onPressed: () => Navigator.of(sheet).pop(false),
            child: Text(sheet.l10n.packCancel),
          ),
        ],
      ),
    );
  },
);

/// The last warning before downloaded files are deleted: what goes, what it
/// costs, and a box to tick before the button works.
class _DeleteWarning extends StatefulWidget {
  const _DeleteWarning({required this.title, required this.body});

  final String title;
  final String body;

  @override
  State<_DeleteWarning> createState() => _DeleteWarningState();
}

class _DeleteWarningState extends State<_DeleteWarning> {
  bool _understood = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 4, 24, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.warning_amber_rounded, size: 36, color: scheme.error),
          const SizedBox(height: 8),
          Text(
            widget.title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            widget.body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: _understood,
            onChanged: (value) => setState(() => _understood = value ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.packDeleteAck),
          ),
          const SizedBox(height: 8),
          FilledButton(
            // Nothing is deleted until the box is ticked.
            onPressed: _understood
                ? () => Navigator.of(context).pop(true)
                : null,
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            child: Text(l10n.packDeletePermanently),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.packCancel),
          ),
        ],
      ),
    );
  }
}

/// Words of the notification of [edition]'s download.
PackNotificationText packNotificationText(
  MushafEdition edition,
  AppLocalizations l10n,
) {
  final name = edition.name(l10n.localeName);
  return PackNotificationText(
    runningTitle: l10n.packNotifyRunningTitle(name),
    runningBody: l10n.packNotifyRunningBody,
    completeTitle: l10n.packNotifyCompleteTitle(name),
    completeBody: l10n.packNotifyCompleteBody,
    errorTitle: l10n.packNotifyErrorTitle(name),
    errorBody: l10n.packNotifyErrorBody,
  );
}
