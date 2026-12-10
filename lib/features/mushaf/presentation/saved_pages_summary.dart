import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_progress_ring.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/domain/app_settings.dart';
import '../application/saved_pages_provider.dart';
import '../domain/saved_pages.dart';

/// How much of a reading is on the phone, in words: "120 pages of 604 on
/// your phone", or "All on your phone"; with the room the files take when
/// [withSize] and it is known.
String savedPagesText(
  AppLocalizations l10n,
  String Function(int) digits,
  SavedPages saved, {
  bool withSize = false,
}) {
  final amount = saved.complete
      ? l10n.savedPagesWhole
      : l10n.savedPagesOf(
          saved.count,
          digits(saved.count),
          digits(saved.pageCount),
        );
  if (!withSize || saved.isEmpty || saved.bytes <= 0) return amount;
  return '$amount · ${l10n.savedPagesSize(digits(megabytesOf(saved.bytes)))}';
}

/// [bytes] in whole megabytes, rounded up, so a little is never "0 MB".
int megabytesOf(int bytes) => (bytes / (1024 * 1024)).ceil();

/// A ring that fills as more of [edition] is on the phone, with a book in
/// its middle, or a tick once the whole reading is there. It follows the
/// pages as they come and go.
class SavedPagesRing extends ConsumerWidget {
  /// Creates the ring of [edition], [size] across.
  const SavedPagesRing({
    super.key,
    required this.edition,
    this.size = AppTokens.badgeSmall,
    this.progress,
  });

  /// The reading.
  final MushafEdition edition;

  /// Its width and height.
  final double size;

  /// While the reading downloads, how far it has come, 0–1, shown in place
  /// of the pages counted on the phone, so the ring moves with the bar and
  /// the percent beside it. Null at rest.
  final double? progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedPagesProvider(edition)).value;
    final complete = progress == null && (saved?.complete ?? false);
    return AppProgressRing(
      value: progress ?? saved?.fraction ?? 0,
      size: size,
      child: Icon(complete ? Icons.check_rounded : Icons.menu_book_outlined),
    );
  }
}

/// One line saying how much of [edition] is on the phone, and the room it
/// takes when [withSize]; nothing until that is known, or when it cannot be.
class SavedPagesLine extends ConsumerWidget {
  /// Creates the line of [edition].
  const SavedPagesLine({
    super.key,
    required this.edition,
    this.withSize = false,
    this.style,
  });

  /// The reading.
  final MushafEdition edition;

  /// Whether the room the pages take is said too.
  final bool withSize;

  /// The text's style; the theme's small body text in the muted colour when
  /// null.
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedPagesProvider(edition)).value;
    if (saved == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Text(
      savedPagesText(
        context.l10n,
        ref.watch(digitsFormatterProvider),
        saved,
        withSize: withSize,
      ),
      style:
          style ??
          theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
    );
  }
}
