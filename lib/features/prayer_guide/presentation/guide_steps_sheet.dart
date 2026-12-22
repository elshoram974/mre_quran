import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_reading_text.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/presentation/reading_text_pinch.dart';
import '../application/guide_reading.dart';
import 'guide_blocks.dart';

/// Reads a topic's numbered steps one at a time, in a bottom sheet, as the
/// adhkar's steps sheet reads a list: one step fills the sheet, with where the
/// person is ("Step 3 of 14") above it and Previous / Next under the thumb.
/// A swipe turns too. The notes that follow the steps in the topic come under
/// the last step, whose button closes the sheet.
abstract final class GuideStepsSheet {
  /// Opens [walk]'s steps under [title].
  static Future<void> show(
    BuildContext context, {
    required String title,
    required GuideWalk walk,
  }) => AppSheet.showFilling<void>(
    context: context,
    // Two fingers change the size of the steps' words, as on the page.
    builder: (_, scroll) => ReadingTextPinch(
      scalesReadingText: true,
      child: _StepsBody(title: title, walk: walk, scroll: scroll),
    ),
  );
}

class _StepsBody extends ConsumerStatefulWidget {
  const _StepsBody({
    required this.title,
    required this.walk,
    required this.scroll,
  });

  final String title;
  final GuideWalk walk;

  /// The sheet's scroll controller, for the step on screen: scrolled to its
  /// top, dragging it moves the sheet.
  final ScrollController scroll;

  @override
  ConsumerState<_StepsBody> createState() => _StepsBodyState();
}

class _StepsBodyState extends ConsumerState<_StepsBody> {
  final PageController _pages = PageController();
  int _index = 0;

  /// Least height of the body at the standard text size: the header, a line
  /// or two of the step and the buttons. Small enough that the open sheet
  /// keeps its buttons in view on a small phone at twice the text size.
  static const double _minBodyExtent = 220;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int to) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(to);
    } else {
      _pages.animateToPage(
        to,
        duration: AppTokens.motionMedium,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final steps = widget.walk.steps;
    final last = _index == steps.length - 1;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final body = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        0,
        AppTokens.gutterCompact,
        safeBottom + AppTokens.gutterCompact,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The header stays put; dragging it moves the sheet.
          AppSheetDragArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The guide is Arabic whatever the interface language is.
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: AppSheetTitle(
                    widget.title,
                    icon: Icons.mosque_outlined,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceSmall),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.adhkarStep(digits(_index + 1), digits(steps.length)),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceSmall),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: (_index + 1) / steps.length,
                    borderRadius: BorderRadius.circular(AppTokens.radiusField),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceLarge),
              ],
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pages,
              itemCount: steps.length,
              onPageChanged: (page) => setState(() => _index = page),
              itemBuilder: (context, page) => SingleChildScrollView(
                // Only the step on screen moves the sheet.
                controller: page == _index ? widget.scroll : null,
                primary: false,
                child: _Step(
                  number: digits(page + 1),
                  text: steps[page],
                  notes: page == steps.length - 1
                      ? widget.walk.notes
                      : const [],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          Row(
            spacing: AppTokens.spaceMedium,
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _index == 0 ? null : () => _go(_index - 1),
                  child: Text(l10n.adhkarStepPrevious),
                ),
              ),
              Expanded(
                child: FilledButton(
                  onPressed: last
                      ? () => Navigator.of(context).pop()
                      : () => _go(_index + 1),
                  child: Text(last ? l10n.done : l10n.adhkarStepNext),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    // A sheet dragged lower than the body needs keeps the layout and slides
    // over it, rather than squeezing it.
    final needed =
        MediaQuery.textScalerOf(context).scale(_minBodyExtent) + safeBottom;
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxHeight >= needed
          ? body
          : ClipRect(
              child: OverflowBox(
                alignment: AlignmentDirectional.topCenter,
                minHeight: needed,
                maxHeight: needed,
                child: body,
              ),
            ),
    );
  }
}

/// One step: its number, its words in a size easy to read at arm's length,
/// set in layers like the page's text, and, under the last one, the topic's
/// notes set apart as on the page.
class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text, required this.notes});

  final String number;
  final String text;
  final List<String> notes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The guide is Arabic whatever the interface language is.
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppIconBadge.text(
              number,
              size: AppIconBadgeSize.medium,
              emphasized: true,
            ),
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          AppReadingText(
            text,
            // Regular weight, so the marked words stand out of it.
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w400,
              height: AppTokens.proseLineHeight,
            ),
          ),
          for (final note in notes) ...[
            const SizedBox(height: AppTokens.spaceLarge),
            GuideNoteView(note),
          ],
        ],
      ),
    );
  }
}
