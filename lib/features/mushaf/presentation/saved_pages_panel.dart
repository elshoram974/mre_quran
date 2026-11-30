import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_directional_icon.dart';
import '../../../core/widgets/app_group_card.dart';
import '../../../core/widgets/app_late.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/app_tag.dart';
import '../../../core/widgets/press_scale.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/domain/app_settings.dart';
import '../application/mushaf_packs.dart';
import '../application/saved_pages_provider.dart';
import '../domain/saved_pages.dart';
import 'offline_packs_section.dart';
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
      return const AppLate(child: _Loading());
    }
    final nearest = saved.contains(page) ? null : saved.nearest(page);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(edition: edition, saved: saved),
        const SizedBox(height: AppTokens.spaceMedium),
        if (saved.isEmpty)
          _Empty(edition: edition)
        else if (saved.complete)
          AppNotice(l10n.savedPagesWholeNote, confirmed: true)
        else ...[
          if (nearest != null) ...[
            FilledButton.tonalIcon(
              onPressed: () => onGo(nearest),
              icon: const Icon(Icons.near_me_outlined),
              label: Text(l10n.printedNearestSaved(digits(nearest))),
            ),
            const SizedBox(height: AppTokens.spaceLarge),
          ],
          AppSectionHeader(title: l10n.savedPagesByJuz),
          _JuzMap(metadata: metadata, saved: saved, page: page, onGo: onGo),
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
  final SavedPages saved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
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
                    savedPagesText(l10n, digits, saved, withSize: true),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (!saved.isEmpty && !saved.complete)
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
    final moving = switch (progress) {
      PackProgress(installing: true) => l10n.packInstallingProgress(
        digits((progress.fraction * 100).floor()),
      ),
      PackProgress(active: true) => l10n.packDownloading(
        digits((progress.transfer * 100).floor()),
      ),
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

/// Each juz as a tile filled in where its pages are saved; a tap goes to
/// the juz's first saved page.
class _JuzMap extends StatelessWidget {
  const _JuzMap({
    required this.metadata,
    required this.saved,
    required this.page,
    required this.onGo,
  });

  final QuranMetadata metadata;
  final SavedPages saved;
  final int page;
  final ValueChanged<int> onGo;

  /// How many tiles a row may hold: a whole share of the 30 juz, so the
  /// rows come out even.
  static const List<int> _columns = [15, 10, 6, 5, 3];

  /// The least width of a tile at the normal text size.
  static const double _tileWidth = AppTokens.minTarget;

  @override
  Widget build(BuildContext context) {
    final juzs = metadata.juzs;
    final current = metadata.juzOfPage(page).number;
    final least = MediaQuery.textScalerOf(context).scale(_tileWidth);
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppTokens.spaceSmall;
        final columns = _columns.firstWhere(
          (count) =>
              (constraints.maxWidth - gap * (count - 1)) / count >= least,
          orElse: () => _columns.last,
        );
        final rows = (juzs.length / columns).ceil();
        return Column(
          children: [
            for (var row = 0; row < rows; row++) ...[
              if (row > 0) const SizedBox(height: gap),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var column = 0; column < columns; column++) ...[
                      if (column > 0) const SizedBox(width: gap),
                      Expanded(
                        child: row * columns + column < juzs.length
                            ? _juzTile(juzs, row * columns + column, current)
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _juzTile(List<Juz> juzs, int index, int current) {
    final juz = juzs[index];
    final last = index + 1 < juzs.length
        ? juzs[index + 1].startPage - 1
        : metadata.pageCount;
    final first = juz.startPage;
    final target = saved.firstIn(first, last);
    return _JuzTile(
      number: juz.number,
      first: first,
      last: last,
      saved: saved,
      current: juz.number == current,
      onTap: target == null ? null : () => onGo(target),
    );
  }
}

class _JuzTile extends ConsumerWidget {
  const _JuzTile({
    required this.number,
    required this.first,
    required this.last,
    required this.saved,
    required this.current,
    required this.onTap,
  });

  final int number;
  final int first;
  final int last;
  final SavedPages saved;
  final bool current;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final digits = ref.watch(digitsFormatterProvider);
    final count = saved.countIn(first, last);
    final total = last - first + 1;
    final full = count == total;
    final background = full
        ? scheme.primaryContainer
        : scheme.surfaceContainerHigh;
    final foreground = full
        ? scheme.onPrimaryContainer
        : count == 0
        ? scheme.onSurfaceVariant
        : scheme.onSurface;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTokens.radiusBadge),
      side: current
          ? BorderSide(color: scheme.primary, width: AppTokens.selectedOutline)
          : BorderSide.none,
    );
    final tile = Material(
      color: background,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppTokens.minTarget),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppTokens.spaceSmall,
              vertical: AppTokens.spaceSmall,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  digits(number),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: foreground,
                    fontWeight: count > 0 ? FontWeight.w700 : null,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceTiny),
                _PageStrip(
                  saved: [
                    for (var p = first; p <= last; p++) saved.contains(p),
                  ],
                  filled: scheme.primary,
                  empty: scheme.outlineVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Semantics(
      button: onTap != null,
      enabled: onTap != null,
      label: l10n.savedJuzLabel(digits(number), digits(count), digits(total)),
      excludeSemantics: true,
      child: onTap == null
          ? Opacity(opacity: AppTokens.inertOpacity, child: tile)
          : PressScale(child: tile),
    );
  }
}

/// A juz's pages as small marks in two rows, a saved one filled. They run
/// right to left in every language, as the Mushaf's pages do.
class _PageStrip extends StatelessWidget {
  const _PageStrip({
    required this.saved,
    required this.filled,
    required this.empty,
  });

  final List<bool> saved;
  final Color filled;
  final Color empty;

  static const double _mark = 4;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _mark * 2 + AppTokens.spaceHairline,
    width: double.infinity,
    child: CustomPaint(
      painter: _PageStripPainter(saved: saved, filled: filled, empty: empty),
    ),
  );
}

class _PageStripPainter extends CustomPainter {
  _PageStripPainter({
    required this.saved,
    required this.filled,
    required this.empty,
  });

  final List<bool> saved;
  final Color filled;
  final Color empty;

  @override
  void paint(Canvas canvas, Size size) {
    if (saved.isEmpty) return;
    const gap = 1.0;
    const rows = 2;
    final columns = (saved.length / rows).ceil();
    final width = math.max(1.0, (size.width - gap * (columns - 1)) / columns);
    final height = (size.height - AppTokens.spaceHairline) / rows;
    final on = Paint()..color = filled;
    final off = Paint()..color = empty;
    for (var i = 0; i < saved.length; i++) {
      final row = i ~/ columns;
      final column = i % columns;
      // mushaf-physical-geometry: the first page sits at the right end, as
      // in the Mushaf, whatever the language.
      final right = size.width - column * (width + gap);
      final top = row * (height + AppTokens.spaceHairline);
      canvas.drawRRect(
        RRect.fromLTRBR(
          right - width,
          top,
          right,
          top + height,
          const Radius.circular(1),
        ),
        saved[i] ? on : off,
      );
    }
  }

  @override
  bool shouldRepaint(_PageStripPainter old) =>
      old.filled != filled || old.empty != empty || !_same(old.saved, saved);

  static bool _same(List<bool> a, List<bool> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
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

/// The panel's shape while what is on the phone is read: the header and a
/// few rows of juz.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const AppShimmer(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            SkeletonBox(
              width: AppTokens.badgeMedium,
              height: AppTokens.badgeMedium,
            ),
            SizedBox(width: AppTokens.spaceMedium),
            Expanded(child: SkeletonBox(height: AppTokens.badgeMedium)),
          ],
        ),
        SizedBox(height: AppTokens.spaceLarge),
        SkeletonBox(height: AppTokens.minTarget),
        SizedBox(height: AppTokens.spaceSmall),
        SkeletonBox(height: AppTokens.minTarget),
      ],
    ),
  );
}
