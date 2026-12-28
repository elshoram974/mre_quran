import 'dart:async';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/widgets/app_snack_bar.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/quran_colors.dart';
import '../../../core/widgets/app_action_strip.dart';
import '../../../core/widgets/app_directional_icon.dart';
import '../../../core/widgets/app_group_card.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../../bookmarks/application/bookmarks_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../recitation/application/recitation_controller.dart';
import '../../recitation/application/recitation_providers.dart';
import '../../recitation/presentation/add_to_playlist_sheet.dart';
import '../../recitation/presentation/recitation_picker_sheet.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../../quran_text/domain/ayah_texts.dart';
import '../../settings/application/digits_provider.dart';
import '../domain/mushaf_edition.dart';
import 'ayah_share_format.dart';
import 'ayah_share_sheet.dart';
import 'asbab_sheet.dart';
import 'tafsir_sheet.dart';

/// Opens the actions for [target]: copy with its reference, read its tafsir
/// (the reading [tafsir] it is from; none when null), share, choose more ayahs with it when
/// [onSelectMore] is given, and, when [bookmarks] is on, bookmark. The ayah itself floats above the sheet, so the person sees
/// what they are about to copy or share.
///
/// Bookmarks hold the app's own ayah numbers, so another reading, which may
/// number its ayahs differently, offers none.
Future<void> showAyahActions(
  BuildContext context,
  AyahTexts text,
  AyahRef target, {
  bool bookmarks = true,
  MushafEdition? tafsir = MushafEditions.hafs,
  VoidCallback? onSelectMore,
}) => AppSheet.show<void>(
  context: context,
  above: AyahPreview(text: text, ayah: target),
  builder: (_) => _AyahActions(
    text: text,
    target: target,
    bookmarks: bookmarks,
    tafsir: tafsir,
    onSelectMore: onSelectMore,
  ),
);

/// The ayah on one line in its Mushaf script, over where it is. A long ayah
/// keeps to one line and glides through itself, from its first word to its
/// last and back, and can be scrolled by hand.
class AyahPreview extends ConsumerWidget {
  /// Creates the preview of [ayah].
  const AyahPreview({super.key, required this.text, required this.ayah});

  /// The reading's text.
  final AyahTexts text;

  /// The ayah shown.
  final AyahRef ayah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = QuranColors.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: AppSurfaceCard(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // The Quran reads right to left in every app language.
              Directionality(
                textDirection: TextDirection.rtl,
                child: _AyahMarquee(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: text.display(ayah)),
                        TextSpan(
                          text: switch (text.mark(ayah)) {
                            final String mark => ' $mark',
                            null => ' ﴿${digits(ayah.ayah)}﴾',
                          },
                          style: TextStyle(color: colors.ayahNumber),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontFamily: text.fontFamily,
                      fontSize: 22,
                      height: 1.7,
                      color: colors.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${text.metadata.surah(ayah.surah).nameIn(context.l10n.localeName)} · '
                '${context.l10n.ayahNumber(digits(ayah.ayah))}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AyahActions extends ConsumerWidget {
  const _AyahActions({
    required this.text,
    required this.target,
    required this.bookmarks,
    required this.tafsir,
    required this.onSelectMore,
  });

  final AyahTexts text;
  final AyahRef target;
  final bool bookmarks;
  final MushafEdition? tafsir;
  final VoidCallback? onSelectMore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final bookmarked = ref.watch(bookmarkedRefsProvider).contains(target);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final selectMore = onSelectMore;

    Future<void> copy() async {
      await Clipboard.setData(
        ClipboardData(
          text: ayahShareText(context, text, AyahRange.single(target), digits),
        ),
      );
      if (!context.mounted) return;
      Navigator.of(context).pop();
      messenger?.showSnackBar(AppSnackBar(l10n.ayahCopied));
    }

    // Closes this sheet and opens [next] from the root, where it outlives it.
    void then(void Function(BuildContext root) next) {
      final root = Navigator.of(context, rootNavigator: true);
      Navigator.of(context).pop();
      next(root.context);
    }

    Future<void> toggleBookmark() async {
      // Captured now: the sheet (and its `ref`) is gone by the time the Undo
      // action can be tapped.
      final notifier = ref.read(bookmarksProvider.notifier);
      await notifier.toggle(target);
      if (!context.mounted) return;
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        AppSnackBar(
          bookmarked ? l10n.bookmarkRemoved : l10n.bookmarkAdded,
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => notifier.toggle(target),
          ),
        ),
      );
    }

    // Taken before the sheet closes, which takes its `ref` with it.
    final player = ref.read(recitationControllerProvider.notifier);
    final toEnd = ref.watch(
      recitationPrefsProvider.select((p) => p.value?.continueToEnd ?? true),
    );
    // What the button says follows what is being heard now.
    final here = ref.watch(currentAyahProvider) == target;
    final status = ref.watch(
      recitationControllerProvider.select((state) => state.status),
    );
    final heard =
        here &&
        (status == RecitationStatus.playing ||
            status == RecitationStatus.loading);
    final held = here && status == RecitationStatus.paused;
    // Something else is queued: this would take its place.
    final elsewhere = !here && status != RecitationStatus.idle;
    void listen() {
      // Pausing and going on keep the sheet: the person is still at it.
      if (heard) return unawaited(player.pause());
      if (held) return unawaited(player.resume());
      Navigator.of(context).pop();
      unawaited(toEnd ? player.playFromAyah(target) : player.playAyah(target));
    }

    // Who «listen» will be heard in; the row changes it, the button above
    // plays without asking.
    final reciter = ref
        .watch(currentReciterProvider)
        .name(Localizations.localeOf(context).languageCode);

    final edition = tafsir;
    // Either may be turned off from afar (`enabled_features`).
    final features = ref.watch(featuresProvider);
    final listening = features.has(AppFeature.readerListening);
    final sharing = features.has(AppFeature.ayahSharing);
    final rows = <Widget>[
      _ActionRow(
        key: const ValueKey('ayahReciter'),
        icon: Icons.record_voice_over_outlined,
        title: reciter,
        subtitle: l10n.recBarReciterTooltip,
        opens: true,
        onTap: () => showReciterPicker(context),
      ),
      // Both always offered: each sheet says when it has nothing recorded.
      if (edition != null) ...[
        if (features.has(AppFeature.tafsir))
          _ActionRow(
            icon: Icons.menu_book_outlined,
            title: l10n.tafsirAction,
            opens: true,
            onTap: () =>
                then((root) => showTafsir(root, edition, text, target)),
          ),
        if (features.has(AppFeature.asbab))
          _ActionRow(
            icon: Icons.history_edu_outlined,
            title: l10n.asbabAction,
            opens: true,
            onTap: () =>
                then((root) => showAyahAsbab(root, edition, text, target)),
          ),
      ],
      if (listening && features.has(AppFeature.playlists))
        _ActionRow(
          icon: Icons.playlist_add_rounded,
          title: l10n.listenSpanAddToPlaylist,
          opens: true,
          onTap: () async {
            // The recordings are numbered as Hafs: an edition's ayah may be
            // two of Hafs's.
            final map = await ref.read(clipMapProvider.future);
            if (!context.mounted) return;
            final hafs = map.hafsOf(target);
            then(
              (root) =>
                  showAddToPlaylistSheet(root, from: hafs.first, to: hafs.last),
            );
          },
        ),
      if (selectMore != null)
        _ActionRow(
          icon: Icons.playlist_add_check_rounded,
          title: l10n.selectAyahs,
          subtitle: l10n.selectionHint,
          onTap: () {
            Navigator.of(context).pop();
            selectMore();
          },
        ),
    ];

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        0,
        AppTokens.gutterCompact,
        AppTokens.gutterCompact,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTokens.spaceMedium,
        children: [
          AppActionStrip(
            actions: [
              if (listening)
                AppStripAction(
                  icon: heard ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  label: heard
                      ? l10n.recBarPause
                      : held
                      ? l10n.playlistResume
                      : elsewhere
                      ? l10n.ayahListenFromHere
                      : l10n.readerListenAction,
                  selected: heard,
                  onTap: listen,
                ),
              if (sharing)
                AppStripAction(
                  icon: Icons.copy_outlined,
                  label: l10n.copyAyah,
                  onTap: copy,
                ),
              if (sharing)
                AppStripAction(
                  icon: Icons.share_outlined,
                  label: l10n.shareAyah,
                  onTap: () => then(
                    (root) =>
                        showAyahShare(root, text, AyahRange.single(target)),
                  ),
                ),
              if (bookmarks && features.has(AppFeature.bookmarks))
                AppStripAction(
                  icon: bookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_add_outlined,
                  label: bookmarked ? l10n.removeBookmark : l10n.addBookmark,
                  selected: bookmarked,
                  onTap: toggleBookmark,
                ),
            ],
          ),
          AppGroupCard(children: rows),
        ],
      ),
    );
  }
}

/// A row of the group under the quick actions: a badge, what it does, and an
/// arrow when it [opens] another sheet.
class _ActionRow extends StatelessWidget {
  const _ActionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.opens = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool opens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: AppIconBadge(icon, size: AppIconBadgeSize.small),
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle!),
    trailing: opens ? const AppForwardChevron() : null,
    onTap: onTap,
  );
}

/// One line that is longer than its room: after a pause it glides to its end,
/// rests, and comes back to its start, again and again; a finger on it stops
/// that and scrolls it by hand. A line that fits stays still, centred. Still
/// too when animations are off. The ends fade, so it reads as more.
class _AyahMarquee extends StatefulWidget {
  const _AyahMarquee({required this.child});

  final Widget child;

  @override
  State<_AyahMarquee> createState() => _AyahMarqueeState();
}

class _AyahMarqueeState extends State<_AyahMarquee> {
  final ScrollController _scroll = ScrollController();
  Timer? _next;
  bool _touched = false;

  /// How fast it glides, in logical pixels a second: slow enough to read.
  static const double _speed = 36;

  @override
  void initState() {
    super.initState();
    _wait(_rest, _forward);
  }

  @override
  void dispose() {
    _next?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  static const Duration _rest = Duration(milliseconds: 1400);

  void _wait(Duration delay, Future<void> Function() then) {
    _next?.cancel();
    _next = Timer(delay, () => unawaited(then()));
  }

  bool get _still =>
      !mounted ||
      _touched ||
      !_scroll.hasClients ||
      _scroll.position.maxScrollExtent <= 0 ||
      MediaQuery.disableAnimationsOf(context);

  Future<void> _forward() async {
    if (_still) return;
    final end = _scroll.position.maxScrollExtent;
    final millis = (end / _speed * 1000).round();
    await _scroll.animateTo(
      end,
      duration: Duration(milliseconds: millis),
      curve: Curves.linear,
    );
    if (!_still) _wait(_rest, _back);
  }

  Future<void> _back() async {
    if (_still) return;
    await _scroll.animateTo(
      0,
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
    );
    if (!_still) _wait(_rest, _forward);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) => ShaderMask(
        // Only the mask's opacity counts: the line fades at both ends.
        shaderCallback: (bounds) => LinearGradient(
          colors: [
            scheme.surface.withValues(alpha: 0),
            scheme.surface,
            scheme.surface,
            scheme.surface.withValues(alpha: 0),
          ],
          stops: const [0, 0.06, 0.94, 1],
        ).createShader(bounds),
        blendMode: BlendMode.dstIn,
        child: NotificationListener<ScrollStartNotification>(
          onNotification: (notification) {
            // A finger on it: it stays where the person takes it.
            if (notification.dragDetails != null) {
              _touched = true;
              _next?.cancel();
            }
            return false;
          },
          child: SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Center(widthFactor: 1, child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
