import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/store_links.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/sharing/app_share_text.dart';
import '../../../core/sharing/sharer.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/quran_colors.dart';
import '../../../core/widgets/app_action_strip.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../../quran_text/domain/ayah_share_text.dart';
import '../../quran_text/domain/ayah_texts.dart';

/// Opens the actions of the basmala that opens [surah]: copy and share. A
/// basmala is not an ayah, so it has no tafsir, bookmark or reference. It
/// floats above the sheet, so the person sees what they are about to copy
/// or share. Nothing opens when [text] has no basmala for the surah.
Future<void> showBasmalaActions(
  BuildContext context,
  AyahTexts text,
  int surah,
) async {
  final copy = text.basmalaCopy(surah);
  final display = text.basmalaDisplay(surah);
  if (copy == null || display == null) return;
  await AppSheet.show<void>(
    context: context,
    above: _BasmalaPreview(
      display: display,
      fontFamily: text.fontFamily,
      surahName: text.metadata.surah(surah).arabicName,
    ),
    builder: (_) => _BasmalaActions(basmala: copy),
  );
}

/// The basmala in the reading's script, over the surah it opens.
class _BasmalaPreview extends StatelessWidget {
  const _BasmalaPreview({
    required this.display,
    required this.fontFamily,
    required this.surahName,
  });

  final String display;
  final String fontFamily;
  final String surahName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = QuranColors.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: AppSurfaceCard(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                display,
                textAlign: TextAlign.center,
                // The Quran reads right to left in every app language.
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: 22,
                  height: 1.7,
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                context.l10n.basmalaOfSurah(surahName),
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

class _BasmalaActions extends ConsumerWidget {
  const _BasmalaActions({required this.basmala});

  /// The basmala as it is copied.
  final String basmala;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final copied = AyahShareText.rightToLeft(basmala);

    Future<void> copy() async {
      await Clipboard.setData(ClipboardData(text: copied));
      if (!context.mounted) return;
      Navigator.of(context).pop();
      messenger?.showSnackBar(AppSnackBar(l10n.ayahsCopied));
    }

    Future<void> share() async {
      final footer = appShareFooter(l10n, ref.read(storeLinksProvider));
      final sharer = ref.read(sharerProvider);
      Navigator.of(context).pop();
      try {
        await sharer.shareText(
          footer == null
              ? copied
              : '$copied\n${AyahShareText.rightToLeft('\n$footer')}',
        );
      } on Object catch (error) {
        AppLogger.debug('Basmala share failed: ${error.runtimeType}');
        messenger?.showSnackBar(AppSnackBar(l10n.shareFailed));
      }
    }

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        0,
        AppTokens.gutterCompact,
        AppTokens.gutterCompact,
      ),
      child: AppActionStrip(
        actions: [
          AppStripAction(
            icon: Icons.copy_outlined,
            label: l10n.copyText,
            onTap: copy,
          ),
          AppStripAction(
            icon: Icons.share_outlined,
            label: l10n.shareAyah,
            onTap: share,
          ),
        ],
      ),
    );
  }
}
