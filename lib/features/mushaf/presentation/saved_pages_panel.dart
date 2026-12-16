import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_directional_icon.dart';
import '../../../core/widgets/app_group_card.dart';
import '../../../core/widgets/app_inert.dart';
import '../../../core/widgets/app_late.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/app_tag.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/domain/app_settings.dart';
import '../application/mushaf_packs.dart';
import '../application/saved_pages_provider.dart';
import '../domain/saved_pages.dart';
import 'offline_packs_section.dart';
import 'saved_juz_map.dart';
import 'saved_pages_summary.dart';

/// The pages of [edition] that are on the phone and open without internet,
/// to go to one: how much of the reading is there; the nearest saved page
/// when [page], the reader's, is not; each juz with its saved pages filled
/// in; and the runs of saved pages with their surahs. [onGo] is given the
/// page chosen.
///
/// It follows the pages as they come and go. An empty reading offers to
/// download it whole; a whole one says it reads offline.
class SavedPagesPanel extends ConsumerWidget {
  /// Creates the panel of [edition], the reader being on [page].
  const SavedPagesPanel({
    super.key,
    required this.edition,
    required this.page,
    required this.onGo,
  });

  /// The reading.
  final MushafEdition edition;

  /// The page the reader is on.
  final int page;

  /// Goes to the page chosen.
  final ValueChanged<int> onGo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final metadata = ref.watch(quranMetadataProvider).value;
    final record = ref.watch(savedPagesProvider(edition));
    final saved = record.value;
    if (saved == null || metadata == null) {
      if (record.hasError) {
        return _Failed(
          onRetry: () => ref.invalidate(savedPagesProvider(edition)),
        );
      }
      // Drawn at once: the reading's name and ring are known, inert until
      // its pages are counted. What follows depends on what is saved, so it
      // alone waits under the shared shimmer, and only after a moment.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppInert(inert: true, child: _Header(edition: edition, saved: null)),
          const SizedBox(height: AppTokens.spaceMedium),
          const AppLate(child: _Loading()),
        ],
      );
    }
    final nearest = saved.contains(page) ? null : saved.nearest(page);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppInert(
          inert: false,
          child: _Header(edition: edition, saved: saved),
        ),
        const SizedBox(height: AppTokens.spaceMedium),
        if (saved.isEmpty)
          _Empty(edition: edition)
        else if (saved.complete)
          AppNotice(l10n.savedPagesWholeNote, confirmed: true)
        else ...[
          if (nearest != null) ...[
            FilledButton.tonalIcon(
              onPressed: () => onGo(nearest),
              icon: const Icon(Icons.find_in_page_outlined),
              label: Text(l10n.printedNearestSaved(digits(nearest))),
            ),
            const SizedBox(height: AppTokens.spaceLarge),
          ],
          AppSectionHeader(title: l10n.savedPagesByJuz),
          SavedJuzMap(metadata: metadata, saved: saved, page: page, onGo: onGo),
          const SizedBox(height: AppTokens.spaceLarge),
          AppSectionHeader(title: l10n.savedPagesRuns),
          _Runs(metadata: metadata, saved: saved, page: page, onGo: onGo),
        ],
      ],
    );
  }
}

/// The reading's name, how much of it is on the phone and the room it
/// takes, and a way to download the rest.
class _Header extends ConsumerWidget {
  const _Header({required this.edition, required this.saved});

  final MushafEdition edition;

  /// What is on the phone; null while it is counted, when the line under the
  /// name says nothing yet.
  final SavedPages? saved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final saved = this.saved;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            SavedPagesRing(edition: edition, size: AppTokens.badgeMedium),
            const SizedBox(width: AppTokens.spaceMedium),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    edition.name(l10n.localeName),
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(
                    saved == null
                        ? ''
                        : savedPagesText(l10n, digits, saved, withSize: true),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (saved != null && !saved.isEmpty && !saved.complete)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _DownloadAction(
              edition: edition,
              label: l10n.savedPagesDownloadRest,
              filled: false,
            ),
          ),
      ],
    );
  }
}

/// Nothing of the reading on the phone yet: why, and how to have it all.
class _Empty extends StatelessWidget {
  const _Empty({required this.edition});

  final MushafEdition edition;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.savedPagesNoneTitle(edition.name(l10n.localeName)),
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: AppTokens.spaceTiny),
        Text(
          l10n.savedPagesNoneBody,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppTokens.spaceMedium),
        _DownloadAction(
          edition: edition,
          label: l10n.printedPageDownload,
          filled: true,
        ),
      ],
    );
  }
}

/// Downloads the whole reading, after asking; while a download runs or is
/// unpacked, says how far it has come instead.
class _DownloadAction extends ConsumerWidget {
  const _DownloadAction({
    required this.edition,
    required this.label,
    required this.filled,
  });

  final MushafEdition edition;
  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final progress = ref.watch(mushafPackProvider(edition)).value;
    // The figure and the words the offline settings show for it.
    final percent = digits(((progress?.overall ?? 0) * 100).floor());
    final moving = switch (progress) {
      PackProgress(active: true) => l10n.packDownloading(percent),
      PackProgress(installing: true) => l10n.packInstallingProgress(percent),
      _ => null,
    };
    if (moving != null) {
      return Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          vertical: AppTokens.spaceSmall,
        ),
        child: Text(
          moving,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      );
    }
    void download() => downloadReading(context, ref, edition);
    const icon = Icon(Icons.download_for_offline_outlined);
    return filled
        ? FilledButton.icon(onPressed: download, icon: icon, label: Text(label))
        : TextButton.icon(onPressed: download, icon: icon, label: Text(label));
  }
}

/// The runs of saved pages, each with its pages, surahs and length; a tap
/// goes to its first page.
class _Runs extends ConsumerWidget {
  const _Runs({
    required this.metadata,
    required this.saved,
    required this.page,
    required this.onGo,
  });

  final QuranMetadata metadata;
  final SavedPages saved;
  final int page;
  final ValueChanged<int> onGo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final language = Localizations.localeOf(context).languageCode;
    return AppGroupCard(
      children: [
        for (final run in saved.runs)
          _RunRow(
            title: run.first == run.last
                ? l10n.pageNumber(digits(run.first))
                : l10n.pageRange(digits(run.first), digits(run.last)),
            subtitle: [
              _surahs(run, language),
              l10n.savedRunCount(
                run.last - run.first + 1,
                digits(run.last - run.first + 1),
              ),
            ].join(' · '),
            here: run.first <= page && page <= run.last,
            onTap: () => onGo(run.first),
          ),
      ],
    );
  }

  String _surahs(PageRun run, String language) {
    final from = metadata.surahAtPage(run.first);
    final to = metadata.surahAtPage(run.last);
    if (from.number == to.number) return from.nameIn(language);
    return '${from.nameIn(language)} – ${to.nameIn(language)}';
  }
}

class _RunRow extends StatelessWidget {
  const _RunRow({
    required this.title,
    required this.subtitle,
    required this.here,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool here;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: here
        ? AppTag(context.l10n.savedHere, tone: AppTagTone.primary)
        : const AppForwardChevron(),
    onTap: onTap,
  );
}

/// What is on the phone could not be read: say so, with another try.
class _Failed extends StatelessWidget {
  const _Failed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppNotice(context.l10n.savedPagesError, error: true),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(onPressed: onRetry, child: Text(context.l10n.retry)),
      ),
    ],
  );
}

/// The part of the panel whose shape waits on what is on the phone, while
/// it is counted: a few rows of juz.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const AppShimmer(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SkeletonBox(height: AppTokens.minTarget),
        SizedBox(height: AppTokens.spaceSmall),
        SkeletonBox(height: AppTokens.minTarget),
      ],
    ),
  );
}
