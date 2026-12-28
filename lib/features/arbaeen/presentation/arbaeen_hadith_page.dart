import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/store_links.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/sharing/app_share_text.dart';
import '../../../core/sharing/sharer.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_action_strip.dart';
import '../../../core/widgets/app_directional_icon.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../quran_text/domain/ayah_share_text.dart';
import '../../settings/application/digits_provider.dart';
import '../application/arbaeen_providers.dart';
import '../domain/arbaeen.dart';

/// One hadith of the forty, read large, with the pages of the others a swipe
/// away: who narrated it, what was said, who collected it, and what to do
/// with it: copy, share, mark it learnt, or test the memory of it.
class ArbaeenHadithPage extends ConsumerStatefulWidget {
  /// Creates the page, opened at the hadith numbered [number].
  const ArbaeenHadithPage({super.key, required this.number});

  /// The hadith it opens at, from 1.
  final int number;

  @override
  ConsumerState<ArbaeenHadithPage> createState() => _ArbaeenHadithPageState();
}

class _ArbaeenHadithPageState extends ConsumerState<ArbaeenHadithPage> {
  late final PageController _pages = PageController(
    initialPage: widget.number - 1,
  );
  late int _current = widget.number;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    unawaited(
      Future<void>.microtask(
        () => ref.read(arbaeenProvider.notifier).setLast(_current),
      ),
    );
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int number) {
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _pages.jumpToPage(number - 1);
    } else {
      unawaited(
        _pages.animateToPage(
          number - 1,
          duration: AppTokens.motionMedium,
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  /// What is copied and shared: the hadith under its place in the book.
  String _text(Hadith hadith) {
    final l10n = context.l10n;
    final digits = ref.read(digitsFormatterProvider);
    return AyahShareText.rightToLeft(
      '${l10n.arbaeenTitle} · ${l10n.arbaeenHadithTitle(digits(hadith.number))}\n'
      '${hadith.text}',
    );
  }

  Future<void> _copy(Hadith hadith) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final message = context.l10n.arbaeenCopied;
    await Clipboard.setData(ClipboardData(text: _text(hadith)));
    messenger?.showSnackBar(AppSnackBar(message));
  }

  Future<void> _share(Hadith hadith) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final message = appShareMessage(
      l10n,
      ref.read(storeLinksProvider),
      _text(hadith),
    );
    try {
      await ref.read(sharerProvider).shareText(message);
    } on Object catch (error) {
      AppLogger.debug('Hadith share failed: ${error.runtimeType}');
      messenger?.showSnackBar(AppSnackBar(l10n.shareFailed));
    }
  }

  Widget _strip(ArbaeenBook hadiths, Set<int> learnt) {
    final l10n = context.l10n;
    final hadith = hadiths.hadiths[_current - 1];
    final done = learnt.contains(_current);
    return AppActionStrip(
      actions: [
        AppStripAction(
          icon: Icons.copy_outlined,
          label: l10n.copyText,
          onTap: () => unawaited(_copy(hadith)),
        ),
        AppStripAction(
          icon: Icons.share_outlined,
          label: l10n.shareAyah,
          onTap: () => unawaited(_share(hadith)),
        ),
        AppStripAction(
          icon: done ? Icons.star_rounded : Icons.star_outline_rounded,
          label: l10n.arbaeenMarkLearnt,
          onTap: () => unawaited(
            ref
                .read(arbaeenProvider.notifier)
                .setMemorised(_current, memorised: !done),
          ),
          selected: done,
        ),
        AppStripAction(
          icon: Icons.psychology_alt_outlined,
          label: _testing ? l10n.arbaeenTestEnd : l10n.arbaeenTest,
          onTap: () => setState(() => _testing = !_testing),
          selected: _testing,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final book = ref.watch(arbaeenBookProvider);
    final learnt = ref.watch(
      arbaeenProvider.select((p) => p.value?.memorised ?? const <int>{}),
    );
    final hadiths = book.value;
    // With large text the actions would leave a line or two of the hadith, so
    // they follow its words instead, and only the way to the next stays put.
    final inList =
        MediaQuery.textScalerOf(context).scale(1) >= AppTokens.stackTextScale;
    final strip = hadiths == null ? null : _strip(hadiths, learnt);
    return AppPageScaffold(
      title: l10n.arbaeenHadithTitle(digits(_current)),
      loading: book.isLoading && !book.hasValue,
      body: hadiths == null
          ? EmptyState(
              icon: Icons.error_outline,
              title: l10n.arbaeenLoadError,
              message: '',
              actionLabel: l10n.retry,
              onAction: () => ref.invalidate(arbaeenBookProvider),
            )
          : Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    key: const ValueKey('arbaeen-pages'),
                    controller: _pages,
                    itemCount: ArbaeenBook.count,
                    onPageChanged: (index) {
                      setState(() => _current = index + 1);
                      unawaited(
                        ref.read(arbaeenProvider.notifier).setLast(index + 1),
                      );
                    },
                    itemBuilder: (context, index) => _HadithView(
                      key: ValueKey(index + 1),
                      hadith: hadiths.hadiths[index],
                      testing: _testing,
                      footer: inList && index + 1 == _current
                          ? Padding(
                              padding: const EdgeInsetsDirectional.only(
                                top: AppTokens.spaceLarge,
                              ),
                              child: strip,
                            )
                          : null,
                    ),
                  ),
                ),
                _Actions(
                  hadith: hadiths.hadiths[_current - 1],
                  strip: inList ? null : strip,
                  onPrevious: _current > 1 ? () => _go(_current - 1) : null,
                  onNext: _current < ArbaeenBook.count
                      ? () => _go(_current + 1)
                      : null,
                ),
              ],
            ),
    );
  }
}

/// The page of one hadith: narrator, words, takhrij.
class _HadithView extends StatefulWidget {
  const _HadithView({
    super.key,
    required this.hadith,
    required this.testing,
    this.footer,
  });

  final Hadith hadith;
  final bool testing;

  /// What scrolls after the words: the actions, at large text.
  final Widget? footer;

  @override
  State<_HadithView> createState() => _HadithViewState();
}

class _HadithViewState extends State<_HadithView> {
  /// The parts the person has touched to see them, while testing.
  final Set<int> _shown = {};

  @override
  void didUpdateWidget(_HadithView old) {
    super.didUpdateWidget(old);
    if (old.testing != widget.testing) _shown.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: AppTokens.evidenceLineHeight,
    );
    final words = theme.textTheme.titleLarge?.copyWith(
      fontSize: AppTokens.adhkarFontSize,
      height: AppTokens.adhkarLineHeight,
    );
    final phrases = widget.hadith.phrases;
    return ContentContainer(
      maxWidth: AppTokens.readingMaxWidth,
      child: ListView(
        padding: pagePadding(context),
        children: [
          // The hadith is Arabic whatever the interface language is.
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text(widget.hadith.lead, style: muted),
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          if (widget.testing) ...[
            Text(l10n.arbaeenTestHint, style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppTokens.spaceSmall),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const ValueKey('arbaeen-reveal-all'),
                onPressed: () => setState(() {
                  _shown.length == phrases.length
                      ? _shown.clear()
                      : _shown.addAll(
                          List<int>.generate(phrases.length, (i) => i),
                        );
                }),
                child: Text(
                  _shown.length == phrases.length
                      ? l10n.arbaeenHideAll
                      : l10n.arbaeenRevealAll,
                ),
              ),
            ),
            Wrap(
              textDirection: TextDirection.rtl,
              spacing: AppTokens.spaceSmall,
              runSpacing: AppTokens.spaceSmall,
              children: [
                for (final (index, phrase) in phrases.indexed)
                  _Phrase(
                    key: ValueKey('phrase-$index'),
                    text: phrase,
                    style: words,
                    shown: _shown.contains(index),
                    onTap: () => setState(
                      () => _shown.contains(index)
                          ? _shown.remove(index)
                          : _shown.add(index),
                    ),
                  ),
              ],
            ),
          ] else
            AppSurfaceCard(
              padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
              child: Text(
                widget.hadith.spoken,
                style: words,
                textDirection: TextDirection.rtl,
              ),
            ),
          const SizedBox(height: AppTokens.spaceLarge),
          AppSectionHeader(title: l10n.arbaeenTakhrij),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text(widget.hadith.takhrij, style: muted),
          ),
          ?widget.footer,
        ],
      ),
    );
  }
}

/// A part of the hadith to say from memory: hidden until it is touched.
class _Phrase extends StatelessWidget {
  const _Phrase({
    super.key,
    required this.text,
    required this.style,
    required this.shown,
    required this.onTap,
  });

  final String text;
  final TextStyle? style;
  final bool shown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: shown ? text : context.l10n.arbaeenHiddenPart,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: shown ? scheme.primaryContainer : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTokens.radiusCard),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppTokens.minTarget,
              minWidth: AppTokens.minTarget,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppTokens.spaceMedium,
                vertical: AppTokens.spaceSmall,
              ),
              child: shown
                  ? Text(
                      text,
                      textDirection: TextDirection.rtl,
                      style: style?.copyWith(color: scheme.onPrimaryContainer),
                    )
                  : Icon(
                      Icons.visibility_outlined,
                      color: scheme.onSurfaceVariant,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What can be done with the hadith, and the way to the next and the last.
class _Actions extends ConsumerWidget {
  const _Actions({
    required this.hadith,
    required this.strip,
    required this.onPrevious,
    required this.onNext,
  });

  final Hadith hadith;

  /// The actions, or null where they scroll with the words.
  final Widget? strip;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppTokens.gutterCompact,
          AppTokens.spaceSmall,
          AppTokens.gutterCompact,
          AppTokens.spaceSmall,
        ),
        child: ContentContainer(
          maxWidth: AppTokens.readingMaxWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ?strip,
              Row(
                children: [
                  IconButton(
                    tooltip: l10n.arbaeenPrevious,
                    onPressed: onPrevious,
                    icon: const AppBackChevron(),
                  ),
                  Expanded(
                    child: Text(
                      '${digits(hadith.number)} / ${digits(ArbaeenBook.count)}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.arbaeenNext,
                    onPressed: onNext,
                    icon: const AppForwardChevron(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
