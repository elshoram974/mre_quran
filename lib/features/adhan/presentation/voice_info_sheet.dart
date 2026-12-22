import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_reading_text.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../domain/adhan_voice.dart';

/// Shows where a recording comes from, and the licence it is shared under
/// when it has one.
abstract final class VoiceInfoSheet {
  /// Opens the sheet for [voice].
  static Future<void> show(BuildContext context, AdhanVoice voice) =>
      AppSheet.show<void>(
        context: context,
        builder: (context) => _Body(voice: voice),
      );
}

class _Body extends StatelessWidget {
  const _Body({required this.voice});

  final AdhanVoice voice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final body = theme.textTheme.bodyLarge?.copyWith(
      height: AppTokens.proseLineHeight,
    );
    // Each line opens with what it is («النسبة:», «الترخيص:»), set apart in
    // the accent colour as explanatory text is (AppReadingText); the address
    // it comes from steps back.
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        AppTokens.spaceTiny,
        AppTokens.gutterCompact,
        MediaQuery.paddingOf(context).bottom + AppTokens.gutterWide,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AppSheetTitle(
            voice.title(language),
            icon: Icons.record_voice_over_outlined,
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          AppReadingText(
            l10n.adhanCreditLine(voice.credit),
            style: body,
            selectable: true,
          ),
          if (voice.license case final license?) ...[
            const SizedBox(height: AppTokens.spaceSmall),
            AppReadingText(
              l10n.adhanLicenseLine('${license.name} · ${license.url}'),
              style: body,
              selectable: true,
            ),
          ],
          const SizedBox(height: AppTokens.spaceMedium),
          // Web addresses read left to right in any language.
          Directionality(
            textDirection: TextDirection.ltr,
            child: SelectableText(
              l10n.adhanSourceLine(voice.sourceUrl),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
