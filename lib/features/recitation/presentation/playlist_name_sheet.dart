import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../domain/playlist.dart';

/// Asks for a playlist's name in a sheet, with [initial] filled in and
/// selected, so a single tap on [confirmLabel] keeps it. Returns the trimmed
/// name, or null when the person cancels or leaves it empty.
Future<String?> showPlaylistNameSheet(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  String initial = '',
}) => AppSheet.show<String>(
  context: context,
  builder: (_) =>
      _NameSheet(title: title, confirmLabel: confirmLabel, initial: initial),
);

class _NameSheet extends StatefulWidget {
  const _NameSheet({
    required this.title,
    required this.confirmLabel,
    required this.initial,
  });

  final String title;
  final String confirmLabel;
  final String initial;

  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  late final TextEditingController _name =
      TextEditingController(text: widget.initial)
        ..selection = TextSelection(
          baseOffset: 0,
          extentOffset: widget.initial.length,
        );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final clean = normalizePlaylistName(_name.text);
    if (clean.isNotEmpty) Navigator.of(context).pop(clean);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        0,
        AppTokens.gutterCompact,
        AppTokens.spaceLarge,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(
              widget.title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          MRETextField(
            controller: _name,
            labelText: l10n.playlistNameLabel,
            autofocus: true,
            selectTextOnFocus: true,
            maxLength: playlistNameMaxLength,
            textInputAction: TextInputAction.done,
            inputFormatters: [FilteringTextInputFormatter.deny('\n')],
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          ListenableBuilder(
            listenable: _name,
            builder: (context, _) => FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(AppTokens.playButton),
              ),
              onPressed: _name.text.trim().isEmpty ? null : _submit,
              child: Text(widget.confirmLabel),
            ),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(AppTokens.minTarget),
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.playlistCancel),
          ),
        ],
      ),
    );
  }
}
