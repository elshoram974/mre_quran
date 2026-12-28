import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../mushaf/presentation/saved_pages_summary.dart';
import '../../settings/application/digits_provider.dart';
import '../application/tafsir_books_provider.dart';
import '../application/tafsir_downloads_provider.dart';
import '../domain/tafsir_book.dart';
import 'tafsir_names.dart';

/// The classical tafsirs, each downloaded on its own to be read without
/// internet, and deleted when not wanted. Al-Muyassar is part of the app.
class TafsirDownloadsPage extends ConsumerWidget {
  /// Creates the page.
  const TafsirDownloadsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final books = ref.watch(tafsirBooksProvider).value ?? const [];
    return AppPageScaffold(
      title: l10n.offlineHubTafsir,
      body: ContentContainer(
        child: ListView(
          padding: pagePadding(context),
          children: [
            Text(
              l10n.tafsirDownloadsIntro,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            for (final book in books) ...[
              const SizedBox(height: AppTokens.spaceMedium),
              _TafsirTile(book),
            ],
          ],
        ),
      ),
    );
  }
}

/// One tafsir: how much of it is on the device, and its download, stop and
/// delete buttons.
class _TafsirTile extends ConsumerWidget {
  const _TafsirTile(this.book);

  final TafsirBook book;

  Future<void> _delete(BuildContext context, WidgetRef ref, int bytes) async {
    final l10n = context.l10n;
    final digits = ref.read(digitsFormatterProvider);
    final notifier = ref.read(tafsirDownloadProvider(book).notifier);
    final confirmed = await AppConfirmSheet.show(
      context: context,
      title: l10n.packDeleteWarnTitle(tafsirShortName(l10n, book)),
      message: l10n.tafsirDeleteBody(digits(megabytesOf(bytes))),
      confirmLabel: l10n.packDelete,
      cancelLabel: l10n.packCancel,
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
    if (confirmed) await notifier.delete();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final digits = ref.watch(digitsFormatterProvider);
    final provider = tafsirDownloadProvider(book);
    final state = ref.watch(provider).value;
    final percent = digits(((state?.fraction ?? 0) * 100).floor());
    final status = switch (state) {
      null => l10n.packChecking,
      TafsirDownload(active: true) => l10n.packDownloadingSize(
        percent,
        digits(megabytesOf(state.totalBytes)),
      ),
      TafsirDownload(complete: true) =>
        '${l10n.packReady} · ${l10n.packOnDevice(digits(megabytesOf(state.bytes)))}',
      TafsirDownload(offline: true) => l10n.tafsirDownloadOffline,
      TafsirDownload(failed: true) => l10n.tafsirDownloadStopped,
      TafsirDownload(partial: true) => l10n.tafsirDownloadSurahs(
        digits(state.surahs),
        digits(state.totalSurahs),
      ),
      _ => l10n.packNotDownloaded(digits(megabytesOf(state.totalBytes))),
    };
    void start() => ref.read(provider.notifier).start();
    final delete = IconButton(
      tooltip: l10n.packDelete,
      color: scheme.error,
      icon: const Icon(Icons.delete_outline_rounded),
      onPressed: () => _delete(context, ref, state?.bytes ?? 0),
    );
    final Widget? action = switch (state) {
      null => null,
      TafsirDownload(active: true) => IconButton(
        tooltip: l10n.packPause,
        icon: const Icon(Icons.pause_rounded),
        onPressed: () => ref.read(provider.notifier).stop(),
      ),
      TafsirDownload(complete: true) => delete,
      TafsirDownload(partial: true) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          delete,
          FilledButton.tonal(onPressed: start, child: Text(l10n.packResume)),
        ],
      ),
      _ => FilledButton.tonal(onPressed: start, child: Text(l10n.packDownload)),
    };
    // At large text a worded button leaves the name no room beside it.
    final stacked =
        MediaQuery.textScalerOf(context).scale(1) >= AppTokens.stackTextScale;
    return AppCard(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTokens.spaceMedium,
        AppTokens.spaceMedium,
        AppTokens.spaceSmall,
        AppTokens.spaceMedium,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const AppIconBadge(Icons.menu_book_outlined),
              const SizedBox(width: AppTokens.spaceMedium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tafsirShortName(l10n, book),
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(book.title, style: theme.textTheme.bodySmall),
                    Text(
                      status,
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
          if (state != null && state.active)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                top: AppTokens.spaceMedium,
                end: AppTokens.spaceSmall,
              ),
              child: LinearProgressIndicator(
                value: state.fraction,
                semanticsLabel: l10n.packProgressLabel(
                  tafsirShortName(l10n, book),
                  status,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
