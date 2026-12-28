import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';

/// Draws the pages saved on the phone to choose from; `go` takes the page
/// chosen and closes the sheet with it.
typedef SavedPagesBuilder = Widget Function(
  BuildContext context,
  ValueChanged<int> go,
);

/// Asks which page to open, starting at [page], with a field and slider over
/// the [pageCount] pages. Returns the chosen page, or null.
///
/// With [savedPages], the sheet has a second tab, the pages saved on the
/// phone, beside every page; it opens on that one when [startOnSaved].
Future<int?> showGoToPage(
  BuildContext context, {
  required int page,
  required int pageCount,
  required String Function(int) digits,
  SavedPagesBuilder? savedPages,
  bool startOnSaved = false,
}) => AppSheet.show<int>(
  context: context,
  builder: (_) => _GoToPage(
    initial: page,
    pageCount: pageCount,
    digits: digits,
    savedPages: savedPages,
    startOnSaved: startOnSaved,
  ),
);

/// The two ways to choose a page.
enum _Tab { every, saved }

class _GoToPage extends StatefulWidget {
  const _GoToPage({
    required this.initial,
    required this.pageCount,
    required this.digits,
    required this.savedPages,
    required this.startOnSaved,
  });

  final int initial;
  final int pageCount;
  final String Function(int) digits;
  final SavedPagesBuilder? savedPages;
  final bool startOnSaved;

  @override
  State<_GoToPage> createState() => _GoToPageState();
}

class _GoToPageState extends State<_GoToPage> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.digits(widget.initial),
  );
  late int _page = widget.initial;
  late _Tab _tab = widget.savedPages != null && widget.startOnSaved
      ? _Tab.saved
      : _Tab.every;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final savedPages = widget.savedPages;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        AppTokens.spaceTiny,
        AppTokens.gutterCompact,
        AppTokens.sheetEndPadding,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetTitle(l10n.goToPage, icon: Icons.find_in_page_outlined),
          const SizedBox(height: 16),
          if (savedPages != null) ...[
            AppSegmentedControl<_Tab>(
              value: _tab,
              segments: {
                _Tab.every: l10n.goToPageAll,
                _Tab.saved: l10n.goToPageSaved,
              },
              onChanged: (tab) {
                // The keyboard is for the page number only.
                FocusScope.of(context).unfocus();
                setState(() => _tab = tab);
              },
            ),
            const SizedBox(height: 16),
          ],
          AnimatedSize(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : AppTokens.motionMedium,
            alignment: AlignmentDirectional.topCenter,
            child: savedPages != null && _tab == _Tab.saved
                ? savedPages(context, (page) => Navigator.of(context).pop(page))
                : _byNumber(context),
          ),
        ],
      ),
    );
  }

  /// Every page: a field for its number and a slider.
  Widget _byNumber(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = widget.digits;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MRETextField(
          controller: _controller,
          labelText: l10n.goToPage,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.go,
          inputFormatters: [_PageNumberFormatter(widget.pageCount)],
          onChanged: _onPageTextChanged,
          onFieldSubmitted: (_) => _submit(context),
        ),
        const SizedBox(height: 16),
        Text(
          digits(_page),
          textAlign: TextAlign.center,
          style: theme.textTheme.displaySmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        Text(
          l10n.pageOfTotal(digits(_page), digits(widget.pageCount)),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        // The Mushaf runs right to left: page 1 at the right end.
        Directionality(
          textDirection: TextDirection.rtl,
          child: Slider(
            value: _page.toDouble(),
            min: 1,
            max: widget.pageCount.toDouble(),
            divisions: widget.pageCount - 1,
            label: digits(_page),
            semanticFormatterCallback: (value) => l10n.pageOfTotal(
              digits(value.round()),
              digits(widget.pageCount),
            ),
            onChanged: (value) => _setPage(value.round()),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _isValidInput ? () => _submit(context) : null,
          child: Text(l10n.goToPageAction),
        ),
      ],
    );
  }

  bool get _isValidInput => _parsePage(_controller.text) != null;

  void _onPageTextChanged(String value) {
    final page = _parsePage(value);
    setState(() {
      if (page != null) _page = page;
    });
  }

  void _setPage(int page) {
    final text = widget.digits(page);
    setState(() {
      _page = page;
      _controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    });
  }

  void _submit(BuildContext context) {
    final page = _parsePage(_controller.text);
    if (page != null) Navigator.of(context).pop(page);
  }

  int? _parsePage(String value) {
    if (value.isEmpty) return null;
    final page = int.tryParse(_normalizeDigits(value));
    return page != null && page >= 1 && page <= widget.pageCount ? page : null;
  }
}

class _PageNumberFormatter extends TextInputFormatter {
  _PageNumberFormatter(this.maximum);

  final int maximum;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;
    final page = int.tryParse(_normalizeDigits(newValue.text));
    if (page == null || page < 1 || page > maximum) return oldValue;
    return newValue;
  }
}

String _normalizeDigits(String value) => value
    .replaceAllMapped(
      RegExp('[٠-٩]'),
      (match) =>
          String.fromCharCode(match.group(0)!.codeUnitAt(0) - 0x660 + 0x30),
    )
    .replaceAllMapped(
      RegExp('[۰-۹]'),
      (match) =>
          String.fromCharCode(match.group(0)!.codeUnitAt(0) - 0x6f0 + 0x30),
    );
