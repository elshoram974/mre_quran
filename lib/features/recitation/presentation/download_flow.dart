import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/network/network_status.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/downloads_providers.dart';
import '../application/recitation_controller.dart';
import '../application/recitation_providers.dart';
import '../domain/audio_download.dart';
import '../domain/recitation_item.dart';
import '../domain/reciter.dart';
import '../domain/surah_timings.dart';
import 'recitation_storage_format.dart';

/// A run to download and who says it.
typedef DownloadRequest = ({Reciter reciter, AyahSpan span});

/// Downloads of more than this are asked about first.
const int largeDownloadBytes = 100 * 1024 * 1024;

/// On mobile data, downloads of more than this are asked about first.
const int mobileDownloadBytes = 10 * 1024 * 1024;

/// The items of [items] with something not yet on the phone. With
/// [anyFiles], a file for each ayah will do for a reciter who now has one
/// recording for each surah (D-258); without, it is that recording which is
/// asked for.
Future<List<RecitationItem>> _unsaved(
  ProviderContainer container,
  Iterable<RecitationItem> items, {
  bool anyFiles = false,
}) async {
  final store = container.read(ayahAudioStoreProvider);
  final saved = <String, Set<(int, int)>>{};
  final missing = <RecitationItem>[];
  for (final item in items) {
    final files = saved[item.reciterId] ??= await store.savedFiles(
      item.reciterId,
    );
    final here = anyFiles
        ? allSaved([item], files)
        : audioFilesOf([item]).every((f) => files.contains((f.surah, f.ayah)));
    if (!here) missing.add(item);
  }
  return missing;
}

/// About how large [items] are, as words. Without the text ([letters]), a
/// typical ayah's length stands in.
(int, String) _size(
  BuildContext context,
  ProviderContainer container,
  List<RecitationItem> items,
  int? Function(AyahRef)? letters,
  Duration? Function(Reciter reciter, int surah)? recordingLength,
) {
  final l10n = context.l10n;
  final digits = container.read(displayDigitsFormatterProvider);
  final bytes = estimateBytes(
    items,
    lettersOf: letters,
    recordingLength: recordingLength,
  );
  return (bytes, formatStorageSize(l10n, bytes, digits));
}

/// How long the recording of a surah is, for a reciter whose recordings are
/// one for each surah: the whole recording is what is downloaded, however few
/// ayahs were asked for. Their timings are loaded here.
Future<Duration? Function(Reciter reciter, int surah)> _recordingLengths(
  ProviderContainer container,
  Iterable<RecitationItem> items,
) async {
  final timings = <String, SurahTimings>{};
  for (final reciter in {
    for (final item in items)
      if (item.reciter.isSurahRecording) item.reciter,
  }) {
    try {
      timings[reciter.id] = await container.read(
        surahTimingsProvider(reciter).future,
      );
    } on Object {
      // The size is then rougher.
    }
  }
  return (Reciter reciter, int surah) =>
      timings[reciter.id]?.estimatedLength(surah);
}

void _say(ScaffoldMessengerState? messenger, String message) => messenger
  ?..hideCurrentSnackBar()
  ..showSnackBar(AppSnackBar(message));

/// Starts downloading [requests]: says how large it is, asks first on mobile
/// data or when large, and says plainly when there is no internet. [context]
/// and [container] must outlive any sheet the request came from. A button that
/// shows the progress itself passes [announce] false, so no notice covers the
/// page to say it began.
Future<void> startDownload(
  BuildContext context,
  ProviderContainer container,
  List<DownloadRequest> requests, {
  bool announce = true,
}) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final metadata = await container.read(quranMetadataProvider.future);
  final items = [
    for (final r in requests)
      ...RecitationQueue.spanItems(
        r.reciter,
        r.span.from,
        r.span.to,
        (s) => metadata.surahs[s - 1].ayahCount,
      ),
  ];
  final missing = await _unsaved(container, items);
  final wholeSurahs = missing.any((item) => item.reciter.isSurahRecording);
  var size = '';
  if (missing.isNotEmpty) {
    final network = await container.read(networkKindProvider)();
    if (network == NetworkKind.offline) {
      _say(messenger, l10n.dlOffline);
      return;
    }
    int? Function(AyahRef)? letters;
    try {
      letters = await container.read(recitationLettersProvider.future);
    } on Object {
      // The size is then rougher.
    }
    final lengths = await _recordingLengths(container, missing);
    if (!context.mounted) return;
    final (bytes, words) = _size(context, container, missing, letters, lengths);
    size = words;
    final free = await container.read(heardAudioProvider).freeBytes();
    if (free != null && bytes > free - downloadFreeFloor) {
      _say(
        messenger,
        l10n.dlNoSpace(
          size,
          formatStorageSize(
            l10n,
            free,
            container.read(displayDigitsFormatterProvider),
          ),
        ),
      );
      return;
    }
    if (!context.mounted) return;
    final mobile =
        network == NetworkKind.mobile && bytes >= mobileDownloadBytes;
    if (mobile || bytes >= largeDownloadBytes) {
      if (!context.mounted) return;
      final sure = await AppConfirmSheet.show(
        context: context,
        title: l10n.dlConfirmTitle(size),
        message: [
          mobile ? l10n.dlConfirmMobile : l10n.dlConfirmLarge,
          if (wholeSurahs) l10n.dlConfirmSurahs,
        ].join('\n'),
        confirmLabel: l10n.dlDownload,
        cancelLabel: l10n.dlCancel,
        offers: true,
        icon: Icons.download_rounded,
      );
      if (!sure) return;
    }
  }
  // Even when all of it is here, asking keeps it from being trimmed.
  await _add(container, requests);
  // What is downloaded may be heard without a connection, from a playlist
  // too: the isti'adha between its passages is kept with it.
  unawaited(
    container.read(istiadhaStoreProvider).prefetch({
      for (final r in requests) r.reciter,
    }),
  );
  if (missing.isEmpty) {
    _say(messenger, l10n.dlAlready);
  } else if (announce) {
    _say(
      messenger,
      wholeSurahs ? l10n.dlStartedSurahs(size) : l10n.dlStarted(size),
    );
  }
}

Future<void> _add(
  ProviderContainer container,
  List<DownloadRequest> requests,
) async {
  final byReciter = <Reciter, List<AyahSpan>>{};
  for (final r in requests) {
    (byReciter[r.reciter] ??= []).add(r.span);
  }
  final notifier = container.read(downloadsProvider.notifier);
  for (final MapEntry(:key, :value) in byReciter.entries) {
    await notifier.add(key, value);
  }
}

enum _VoiceChoice { change, download }

/// Changes the reciter. When something is playing and what is coming is not on
/// the phone in the new voice, says so first and offers to download it.
Future<void> changeReciterWithNotice(
  BuildContext context,
  ProviderContainer container,
  Reciter reciter,
) async {
  final controller = container.read(recitationControllerProvider.notifier);
  if (!container.read(recitationControllerProvider).isActive) {
    return controller.changeReciter(reciter);
  }
  final revoiced = await controller.itemsRevoicedBy(reciter);
  final missing = await _unsaved(container, revoiced, anyFiles: true);
  if (missing.isEmpty) return controller.changeReciter(reciter);
  final network = await container.read(networkKindProvider)();
  if (!context.mounted) return;
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final name = reciter.name(l10n.localeName);
  final offline = network == NetworkKind.offline;
  final lengths = await _recordingLengths(container, missing);
  if (!context.mounted) return;
  // Playing has loaded the text already.
  final (_, size) = _size(
    context,
    container,
    missing,
    container.read(recitationLettersProvider).value,
    lengths,
  );
  final choice = await AppSheet.show<_VoiceChoice>(
    context: context,
    builder: (context) => _VoiceSheet(
      title: l10n.dlVoiceTitle(name),
      message: offline ? l10n.dlVoiceOffline(name) : l10n.dlVoiceMessage(size),
      offline: offline,
    ),
  );
  if (choice == null) return;
  if (choice == _VoiceChoice.download) {
    final metadata = await container.read(quranMetadataProvider.future);
    final spans = spansOf(
      revoiced,
      (s) => metadata.surahs[s - 1].ayahCount,
    ).toSet();
    await _add(container, [
      for (final span in spans) (reciter: reciter, span: span),
    ]);
    _say(
      messenger,
      reciter.isSurahRecording
          ? l10n.dlStartedSurahs(size)
          : l10n.dlStarted(size),
    );
  }
  await controller.changeReciter(reciter);
}

class _VoiceSheet extends StatelessWidget {
  const _VoiceSheet({
    required this.title,
    required this.message,
    required this.offline,
  });

  final String title;
  final String message;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final big = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(AppTokens.minTarget),
    );
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        AppTokens.spaceTiny,
        AppTokens.gutterCompact,
        AppTokens.sheetEndPadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetTitle(title, icon: Icons.download_rounded),
          const SizedBox(height: AppTokens.spaceSmall),
          Text(message, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppTokens.spaceLarge),
          if (offline)
            FilledButton(
              style: big,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.dlOk),
            )
          else ...[
            FilledButton(
              key: const ValueKey('voice-change-download'),
              style: big,
              onPressed: () => Navigator.of(context).pop(_VoiceChoice.download),
              child: Text(l10n.dlVoiceChangeDownload),
            ),
            const SizedBox(height: AppTokens.spaceSmall),
            FilledButton.tonal(
              key: const ValueKey('voice-change'),
              style: big,
              onPressed: () => Navigator.of(context).pop(_VoiceChoice.change),
              child: Text(l10n.dlVoiceChange),
            ),
            const SizedBox(height: AppTokens.spaceSmall),
            TextButton(
              key: const ValueKey('voice-cancel'),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.dlCancel),
            ),
          ],
        ],
      ),
    );
  }
}
